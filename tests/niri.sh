#!/usr/bin/env bash
# Validate Thor's Niri config laid out as the installer does: each file is a
# link to an unrelated path, so relative includes must follow the link.
set -euo pipefail

cd "$(dirname "$0")/../dotfiles/niri"
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/store" "$sandbox/niri/cfg"

place() { # place <source> <target>
  local stored="$sandbox/store/${2//\//-}"
  cp "$1" "$stored"
  ln -s "$stored" "$sandbox/niri/$2"
}
for file in config.kdl cfg/*.kdl; do place "$file" "$file"; done
place outputs/thor.kdl cfg/display.kdl

niri validate -c "$sandbox/niri/config.kdl"
rm "$sandbox/niri/cfg/display.kdl"
if niri validate -c "$sandbox/niri/config.kdl" >/dev/null 2>&1; then
  echo "FAIL: a missing include was accepted" >&2
  exit 1
fi
echo "Niri config is valid; a missing include is rejected"
