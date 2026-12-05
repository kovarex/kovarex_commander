#!/usr/bin/env bash
# Builds the Arch package and a pacman repository database that holds it, in an archlinux:base-devel
# container (ci.yml's pacman job):
#   packaging/arch/build-repo.sh VERSION BINARY README OUT
# OUT gets kovarex-commander-VERSION-1-x86_64.pkg.tar.zst, kovarex-commander.db and
# kovarex-commander.files: the whole repository, which holds the newest package alone.
set -euo pipefail
version=$1 binary=$2 readme=$3 out=$4
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
cp "$here/PKGBUILD" "$binary" "$readme" "$here/../linux/kovarex-commander.desktop" "$here/../linux/kovarex-commander.svg" "$work/"
chmod 755 "$work/kovarex-commander"
# makepkg refuses to run as root.
id builder >/dev/null 2>&1 || useradd -m builder
chown -R builder "$work"
su builder -c "cd '$work' && PKGVER='$version' makepkg --nodeps --noconfirm"
mkdir -p "$out"
cp "$work"/kovarex-commander-"$version"-1-x86_64.pkg.tar.zst "$out/"
cd "$out"
repo-add kovarex-commander.db.tar.gz kovarex-commander-"$version"-1-x86_64.pkg.tar.zst
# repo-add makes .db and .files symbolic links to the archives; a release asset must be the file.
rm kovarex-commander.db kovarex-commander.files
mv kovarex-commander.db.tar.gz kovarex-commander.db
mv kovarex-commander.files.tar.gz kovarex-commander.files
ls -l
