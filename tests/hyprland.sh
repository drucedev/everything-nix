#!/usr/bin/env bash
# Validate Thor's Hyprland config laid out as the installer does: each file is
# a link to an unrelated path, so require() must resolve beside the link.
set -euo pipefail

cd "$(dirname "$0")/../dotfiles/hypr"
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/store" "$sandbox/config/hypr"

place() { # place <source> <target>
  cp "$1" "$sandbox/store/source-$2"
  ln -s "$sandbox/store/source-$2" "$sandbox/config/hypr/$2"
}
place hyprland.lua hyprland.lua
place outputs/thor.lua display.lua

# Not --config: it resolves the link first, unlike a real login.
verify() {
  env -u HYPRLAND_CONFIG XDG_CONFIG_HOME="$sandbox/config" Hyprland --verify-config
}

verify
rm "$sandbox/config/hypr/display.lua"
if verify >/dev/null 2>&1; then
  echo "FAIL: a missing display.lua was accepted" >&2
  exit 1
fi
echo "Hyprland config is valid; a missing display.lua is rejected"
