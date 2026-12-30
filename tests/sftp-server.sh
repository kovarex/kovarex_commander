#!/bin/bash
# Runs the tests with a real SFTP server: OpenSSH's sshd on this machine, on a port of its own, without root,
# taking a key made for the run. HOME is a temporary directory, so ~/.ssh is never touched.
set -euo pipefail
cd "$(dirname "$0")/.."
directory=$(mktemp -d)
port=${PORT:-22022}
sshd=$(command -v sshd || echo /usr/sbin/sshd)
trap 'kill "$(cat "$directory/sshd.pid")" 2>/dev/null || true; rm -rf "$directory"' EXIT
mkdir -p "$directory/home/.ssh" "$directory/served/pub/deep"
printf 'hello\n' > "$directory/served/pub/a.txt"
printf 'deep\n' > "$directory/served/pub/deep/b.txt"
ssh-keygen -q -t ed25519 -N '' -f "$directory/host"
ssh-keygen -q -t ed25519 -N '' -f "$directory/home/.ssh/id_ed25519"
cp "$directory/home/.ssh/id_ed25519.pub" "$directory/authorized"
cat > "$directory/config" <<END
Port $port
ListenAddress 127.0.0.1
HostKey $directory/host
PidFile $directory/sshd.pid
AuthorizedKeysFile $directory/authorized
StrictModes no
UsePAM no
PasswordAuthentication no
Subsystem sftp internal-sftp
END
"$sshd" -f "$directory/config" -E "$directory/log"
kpp debug
REAL_HOME=$HOME
export KOVAREX_COMMANDER_SFTP_TEST="sftp://$(id -un)@127.0.0.1:$port|$directory/served"
env -u SSH_AUTH_SOCK HOME="$directory/home" PATH="$REAL_HOME/.local/bin:$PATH" "${KPP:-$(command -v kpp)}" --test || { cat "$directory/log"; exit 1; }
grep -q "Accepted publickey" "$directory/log" || { echo "the tests never logged in"; exit 1; }
