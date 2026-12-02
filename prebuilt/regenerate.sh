#!/usr/bin/env bash
# Regenerates prebuilt/shaders_bytes.rs in the Windows test VM (penguin/util/vm-ssh.conf; see
# penguin/docs/gpui-shell.md *The Windows VM*): copies src/*.hlsl and gen-shader-bytes.ps1 over, runs
# it, copies the bytes back, and keeps the sources they came from in prebuilt/source/, which build.rs
# compares against src/ — so a shader change without a rerun fails the build instead of shipping
# stale bytes. Rerun after bumping this crate.

set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
crate="$(dirname "$here")"
root="$(dirname "$(dirname "$crate")")"
conf="${VM_SSH_CONF:-${PENGUIN_HOME:-$root/penguin}/util/vm-ssh.conf}"

ssh=(ssh -F "$conf" vm)
remote="gpui-shaders"

"${ssh[@]}" "New-Item -ItemType Directory -Force $remote | Out-Null"
scp -F "$conf" -q "$crate"/src/*.hlsl "$here/gen-shader-bytes.ps1" "vm:$remote/"

"${ssh[@]}" "powershell -NoProfile -ExecutionPolicy Bypass -File $remote\\gen-shader-bytes.ps1" \
    "-Source $remote\\shaders.hlsl -Out $remote\\shaders_bytes.rs"

scp -F "$conf" -q "vm:$remote/shaders_bytes.rs" "$here/shaders_bytes.rs"
chmod 644 "$here/shaders_bytes.rs"
"${ssh[@]}" "Remove-Item -Recurse -Force $remote"

mkdir -p "$here/source"
cp "$crate"/src/*.hlsl "$here/source/"
echo "regenerated $here/shaders_bytes.rs"
