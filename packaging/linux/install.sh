#!/usr/bin/env bash
# Installs kovarex commander for the current user, from this checkout, without root:
#   packaging/linux/install.sh                  builds the release (kpp on PATH) and installs it under ~/.local:
#                                               bin/kovarex-commander, the launcher entry (apps menus, Walker,
#                                               gtk-launch kovarex-commander) and its icon
#   packaging/linux/install.sh --omarchy-shortcut         also makes Omarchy's file manager key, Super+Shift+F,
#                                                        open kovarex commander instead of Nautilus
#   packaging/linux/install.sh --remove-omarchy-shortcut  gives Super+Shift+F back to Omarchy's default
#   packaging/linux/install.sh --uninstall                removes what the install put in place, the shortcut too
# PREFIX=/somewhere installs there instead of ~/.local. Running any of them twice changes nothing more.
# The shortcut is a marked block in ~/.config/hypr/bindings.lua (Omarchy 4.5 and later: o.rebind) or
# bindings.conf (earlier Omarchy: unbind and bindd); the file is copied to *.bak-kovarex-commander first.
# HYPR_CONFIG names another directory for that file (tests).
set -euo pipefail

repository=$(cd "$(dirname "$0")/../.." && pwd)
here="$repository/packaging/linux"
prefix=${PREFIX:-$HOME/.local}
hypr=${HYPR_CONFIG:-$HOME/.config/hypr}
begin='kovarex-commander shortcut: begin (packaging/linux/install.sh --remove-omarchy-shortcut takes it out)'
end='kovarex-commander shortcut: end'

refresh_caches() {
  command -v update-desktop-database >/dev/null && update-desktop-database -q "$prefix/share/applications" || true
  command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -f -t "$prefix/share/icons/hicolor" || true
}

install_program() {
  command -v kpp >/dev/null || { echo "kpp is not on PATH (https://github.com/kovarex/kpp/releases)" >&2; exit 1; }
  (cd "$repository" && kpp release)
  install -Dm755 "$repository/build/release/kovarex-commander" "$prefix/bin/kovarex-commander"
  # The launcher entry names the installed program by its path: a menu's environment need not have
  # ~/.local/bin on its PATH.
  mkdir -p "$prefix/share/applications"
  sed "s|^Exec=kovarex-commander|Exec=$prefix/bin/kovarex-commander|" "$here/kovarex-commander.desktop" \
    > "$prefix/share/applications/kovarex-commander.desktop"
  install -Dm644 "$here/kovarex-commander.svg" "$prefix/share/icons/hicolor/scalable/apps/kovarex-commander.svg"
  refresh_caches
  echo "installed $prefix/bin/kovarex-commander and its launcher entry"
}

uninstall_program() {
  rm -f "$prefix/bin/kovarex-commander" "$prefix/share/applications/kovarex-commander.desktop" \
    "$prefix/share/icons/hicolor/scalable/apps/kovarex-commander.svg"
  refresh_caches
  echo "removed kovarex commander from $prefix"
}

is_omarchy() {
  [[ -n ${OMARCHY_PATH:-} || -d $HOME/.local/share/omarchy || -d /usr/share/omarchy ]] && [[ -d $hypr ]]
}

# Takes the marked block out of the file, and puts back a line the block had commented out.
remove_block() {
  local file=$1
  [[ -f $file ]] || return 0
  awk -v begin="$begin" -v end="$end" '
    index($0, begin) { skipping = 1; next }
    skipping && index($0, end) { skipping = 0; next }
    skipping { next }
    { sub(/^#kovarex-commander-disabled# /, ""); print }
  ' "$file" > "$file.kovarex-commander.tmp"
  mv "$file.kovarex-commander.tmp" "$file"
}

reload_hyprland() {
  command -v hyprctl >/dev/null && [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} && -z ${HYPR_CONFIG:-} ]] && hyprctl reload >/dev/null || true
}

add_shortcut() {
  if ! is_omarchy; then
    echo "not Omarchy (no Omarchy install or no $hypr): the shortcut is left alone"
    return 0
  fi
  local program="$prefix/bin/kovarex-commander"
  if [[ -f $hypr/bindings.lua ]]; then
    local file=$hypr/bindings.lua
    [[ -f $file.bak-kovarex-commander ]] || cp "$file" "$file.bak-kovarex-commander"
    remove_block "$file"
    printf -- '-- %s\no.rebind("SUPER + SHIFT + F", "File manager", { launch = "%s" })\n-- %s\n' \
      "$begin" "$program" "$end" >> "$file"
  else
    local file=$hypr/bindings.conf
    touch "$file"
    [[ -f $file.bak-kovarex-commander ]] || cp "$file" "$file.bak-kovarex-commander"
    remove_block "$file"
    # A binding of the user's own for the key is kept, commented out, until the shortcut is removed.
    sed -i -E 's/^([[:space:]]*bind[a-z]*[[:space:]]*=[[:space:]]*SUPER[[:space:]]+SHIFT[[:space:]]*,[[:space:]]*F[[:space:]]*,)/#kovarex-commander-disabled# \1/' "$file"
    printf '# %s\nunbind = SUPER SHIFT, F\nbindd = SUPER SHIFT, F, File manager, exec, uwsm-app -- %s\n# %s\n' \
      "$begin" "$program" "$end" >> "$file"
  fi
  reload_hyprland
  echo "Super+Shift+F opens kovarex commander ($file; the file before: $file.bak-kovarex-commander)"
}

remove_shortcut() {
  local file
  for file in "$hypr/bindings.lua" "$hypr/bindings.conf"; do
    [[ -f $file ]] && grep -qF "$begin" "$file" && remove_block "$file" && echo "removed the shortcut from $file"
  done
  reload_hyprland
}

case "${1:-}" in
  "") install_program ;;
  --omarchy-shortcut) install_program; add_shortcut ;;
  --remove-omarchy-shortcut) remove_shortcut ;;
  --uninstall) remove_shortcut; uninstall_program ;;
  *) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
