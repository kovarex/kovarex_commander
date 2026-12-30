# kovarex commander

A Total Commander style dual-pane file manager, written in [kpp](https://github.com/kovarex/kpp).

## Goals

- Classic two-panel layout with keyboard-first navigation, in the spirit of Total Commander.
- Cross-platform: Windows and Linux first, macOS later.
- Written entirely in kpp.

## Status

The model, a native window on Linux and a text view.

- `src/core/`: the model, independent of any UI. `Panel` lists a directory (`..`, then directories, then
  files), sorts it by name, extension, size or time (choosing the same column again reverses it), moves a
  cursor, enters directories and goes back up with the cursor on the directory it came from, and keeps a
  selection. `Commander` holds the two panels and which one is active. `FileSystem` is a place a panel lists
  that is not a local directory: an archive (`src/core/archive/`, libarchive) or an FTP or SFTP server
  (`src/core/ftp/`, libcurl), both Linux's only yet.
- `src/ui/`: what the commander asks of a native window (`CommanderWindow`) and the behaviour behind every
  one (`CommanderController`: keys, clicks, column headers). Each platform's window implements the first and
  drives the second.
- `src/platform/gtk/`: Linux's window, GTK 4 with its cairo renderer (fastest to the first frame; a user's own
  `GSK_RENDERER` still wins). Its files start with `requires config::platform == Platform::Linux`, and
  build.kpp gives GTK's include directories and libraries for Linux only, so other platforms' builds never
  read gtk.h. Windows (Win32) and macOS (Cocoa) windows come next; until then they show the text view.
- `src/console/`: `ConsoleView` prints both panels side by side in Total Commander's columns.
- `tests/`: the model's and the controller's tests, on directory trees made under the temporary directory.

Each entry has its type's icon from the desktop's icon theme (by content type, guessed from the name). Enter
on a file opens it with the application the system associates with its type (xdg-mime, `~/.config/mimeapps.list`:
`xdg-mime default sabaki.desktop application/x-go-sgf` makes Enter on an .sgf open Sabaki); an executable
program or script runs.

On Omarchy the window follows the current theme: its palette (`~/.local/state/omarchy/current/theme/colors.toml`)
colours the panels, the cursor and marked entries, GTK follows the theme's light or dark mode and icon theme,
and `omarchy theme set` recolours an open window. Directories are yellow folders whatever the theme.

Keys: arrows, PageUp/PageDown, Home/End move the cursor; Enter opens a directory or file, Backspace or
Ctrl+PageUp goes up, Ctrl+\\ to the root; Alt+Left and Alt+Right go back and forward through the directories
the panel showed; Tab switches panels, Ctrl+U swaps them; Ctrl+H hides or shows hidden files; Ctrl+R reloads
(a panel also reloads by itself when its directory changes on disk); F10 or Ctrl+Q quits. Clicking a column
header sorts by it, a double click opens. A right click on the path above a panel offers Copy path (to the clipboard;
on a server the whole address, without the password). A right click on an entry offers Open, Copy path and, for a file,
Open with..., which lists the installed applications: the type's default and the recommended ones first, typing
filters them.

As in Total Commander, the line above each panel names its drive and its free space ("[USB DISK]  12 345 678 k
of 31 250 000 k free": a USB stick's label as the desktop knows it, else the mount point), an archive's name and
size, or the FTP server; it is updated when the panel moves, after a copy and every 5 seconds, and when a drive is
plugged in or out. The line under each panel counts the marked entries against all of them ("0 k / 1 234 k in
0 / 15 file(s), 0 / 3 dir(s)"). Alt+F1 and Alt+F2 open the drive list for the left and right panel: the root,
home, USB sticks and other drives under /run/media, /media and /mnt, and network shares, each with its free
space; Enter takes the panel there.

Typing letters is Total Commander's quick search: the cursor jumps to the first name that starts with the text,
case ignored ("potě" finds "Potěr"), else to one that starts with it with accents ignored too ("pote" finds it as
well), else to one that contains it. Text comes through the desktop's input method, so dead keys and compose
work. The search takes only what is typed, Backspace (a character back) and Esc; Ctrl+Down and Ctrl+Up go to the
next and previous match. Every other key ends it and does its own work from where it left the cursor: Up, Down,
PageDown, Enter into the directory found, Tab, the F keys. Names sort the same way, accents beside their letters
(Čech between Cech and Cedr).

The command line under the panels runs a command in the active panel's directory: Left or Right (or a click) goes to
it, Ctrl+Enter adds the name under the cursor to it, quoted. Enter runs the command with your shell in a terminal
window, which stays open until Enter so its output can be read; Shift+Enter runs it without a terminal, for programs
with a window of their own. An empty line opens a terminal in the directory. `cd` moves the panel itself (`cd ..`,
`cd ~/Work`, `cd -`). Up and Down bring back earlier commands, Tab returns to the panel, Escape clears the line first.
The terminal is the desktop's (`xdg-terminal-exec`), else one that is installed.

Archives are directories: Enter on a zip, 7z, rar, tar (gz, bz2, xz, zst), iso, cpio or cab opens it in the panel,
`..` at its top leads back out, and a path can go inside one (`kovarex-commander ~/a.zip/docs`). F5 copies out of
it, Space counts a directory's size in it, Enter, F3 or F4 on a file in it opens a copy taken to the temporary
directory. Archives are read-only for now: copying into one, moving, renaming and deleting in one are refused
with a message. On Linux they are read with libarchive; Windows does not open them yet.

FTP and SFTP: Ctrl+F opens the list of saved connections, as in Total Commander: Enter or Connect connects the
active panel, New connection, Edit, Duplicate and Delete change the list. A connection has a name, a protocol (FTP,
FTPS, which is FTP with TLS, or SFTP, which is SSH), a host with an optional port, a user, a password and the
directory to start in; a whole address pasted into its host fills in the rest. The list is
`~/.config/kovarex-commander/connections.ini`; passwords are never written there but go to the desktop's keyring
(the Secret Service, through libsecret), and only when the connection says so. A connection without a saved password
asks for it. New URL connects once, without saving anything: `[ftp://, ftps:// or
sftp://][user@]host[:port][/path]` (no protocol is FTP, no user is anonymous there).

The panel lists the server (MLSD, or LIST where a server has no MLSD), F5 copies down to the other panel and up from
it, F6 moves up, F7 makes a directory there, Enter, F3 or F4 on a file opens a downloaded copy, and Ctrl+Shift+F
disconnects, back to the last local directory. Renaming and deleting on a server come later. A job's transfers have a
connection of their own, so the panel stays usable while a copy runs; listing a directory still waits for the server.
An FTP panel shows the login directory and what is in it; an SFTP one the whole server, starting in the login
directory. SFTP checks the server's host key against `~/.ssh/known_hosts`: an unknown one is shown and added when
accepted, a changed one is refused. Without a password it logs in with the SSH agent's keys or `~/.ssh/id_ed25519`,
`id_ecdsa` or `id_rsa`.
`tests/sftp-server.sh` runs the tests with a real SFTP server on this machine (OpenSSH's sshd, no root needed);
`tests/FtpTests.kpp` runs against a real FTP server when `KOVAREX_COMMANDER_FTP_TEST` names one.

Marking: Insert marks an entry (red) and moves down; Space marks it in place and counts a directory's size (on a
worker thread, shown in the Size column); numpad + and - mark and unmark by pattern (`*.txt;*.md`), numpad *
inverts the marks on files, Ctrl+A marks everything.

The F-key bar under the panels, also clickable: F3 opens the file with its application, F4 in the text editor
(text/plain's application); F5 copies and F6 moves the marked entries (or the one under the cursor) to the other
panel's directory, asking for the target first and then what to do with targets that exist: "Overwrite all", "Skip all" or
"Skip same size" (which copies what is missing and what differs in size, a file cut short for example), for the
files inside directories too; a single file is only overwritten or skipped. As in
Total Commander, a single entry's target is the other panel's directory with the entry's name, its name selected
without the extension, so F6 also renames (in the same directory or on the way). Shift+F6, or a slow second click
on the name under the cursor (slower than a double click), edits the name in place in the list: Enter or a click
elsewhere renames, Escape keeps the old name. F7 makes a directory; F8
or Delete moves to the desktop's trash, Shift+F8 or Shift+Delete deletes for good, each after a question. A
copy, move or delete runs on a worker thread: the window stays responsive, a job longer than 300 ms shows its
progress, and both panels reload when it ends. The progress window shows the file being copied ("from → to")
with a bar of its own, a bar for the whole job, the bytes and files done of all, how many
were skipped (those are not in the totals), the speed and the time left;
files are copied in chunks of 1 MiB, so a big file moves the bars, and Cancel stops in the middle of one and
removes the half-written copy. A copy keeps the source's permissions and modification time.

## Building

Install [kpp](https://github.com/kovarex/kpp/releases) (on Linux it needs clang 19 or later and lld:
`KPP_CLANG=/usr/bin/clang-19` when clang 19 is not the clang on the PATH), and on Linux GTK 4's development
files, libarchive's, libcurl's and libsecret's (Arch: `gtk4`, `libarchive`, `curl`, `libsecret`; Debian and Ubuntu: `libgtk-4-dev`,
`libarchive-dev`, `libcurl4-openssl-dev`, `libsecret-1-dev`). In this directory:

```
kpp debug                                     # build (debug)
kpp kovarex-commander --run [LEFT] [RIGHT]    # open the window on two directories
kpp kovarex-commander --run --console . ..    # print them as text instead
kpp kovarex-commander --run --version        # "kovarex commander 0.1.18 (61d126f)"
kpp --test                                    # run the tests
```

## Installing on Linux from a checkout

`packaging/linux/install.sh` builds the release and installs it for the current user under `~/.local`: the
program, its launcher entry (the apps menu, Walker, `gtk-launch kovarex-commander`) and its icon. On Omarchy,
`packaging/linux/install.sh --omarchy-shortcut` also makes the file manager key, Super+Shift+F, open kovarex
commander instead of Nautilus (a marked block in `~/.config/hypr/bindings.lua`, the file backed up first);
`--remove-omarchy-shortcut` gives the key back, `--uninstall` removes everything. Running them again is
harmless, so the same command sets up another machine.

## Downloads

The newest build is always the [latest release](https://github.com/kovarex/kovarex_commander/releases/latest):
a zip and an installer for Windows, a tar.gz for Linux (x86-64, glibc 2.39 or later, GTK 4.14, libarchive, libcurl and libsecret).

## CI and releases

`.github/workflows/ci.yml` runs `kpp --test`, builds the release configuration and packages it on Linux and
Windows for every push to main and every pull request. Every green push to main publishes the packages as
the release "kovarex commander X.Y.Z", marked Latest. The version works as kpp's (`tools/version.sh`): X.Y is
the `VERSION` file, changed by hand to start a new version, and Z counts the commits since `VERSION` last
changed, so the commit that changes it is X.Y.0. The program knows it from kpp's build information:
build.kpp names the commit that last changed `VERSION` (change it in the same commit, or the next), and CI
checks that `kovarex-commander --version` and the window's title say what `tools/version.sh` says.
A pull request's packages are kept as its run's artifacts for 14 days. `.github/kpp-version` is the kpp
release CI uses; change it to move to a newer kpp.
