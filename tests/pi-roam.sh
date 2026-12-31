#!/usr/bin/env bash
# Start a throwaway Pi Roam with Ivaldi's config and a checkout of the plugins,
# and expect every plugin to load.
# Usage: pi-roam.sh <pi-roam command> <pid-mono checkout>
set -euo pipefail

pi_roam=$(realpath "$1")
plugins=$(realpath "$2")
sandbox=$(mktemp -d)
server=
cleanup() {
  if [[ -n $server ]]; then
    kill "$server" 2>/dev/null || true
    wait "$server" || true
  fi
  rm -rf "$sandbox"
}
trap cleanup EXIT

config=$sandbox/.config/pi/server/default
mkdir -p "$config"
jq --arg plugins "$plugins" '.plugins.sources = [$plugins]' \
  "$(dirname "$0")/../modules/machines/ivaldi/services/pi-roam.json" > "$config/pi.json"

cd "$sandbox"
isolated=(env -i "HOME=$sandbox" "PATH=$PATH")
"${isolated[@]}" "$pi_roam" server --port 0 > log 2>&1 &
server=$!

for _ in {1..60}; do
  sleep 1
  "${isolated[@]}" "$pi_roam" plugin list --json > plugins.json 2>/dev/null || continue
  if jq -e '
    (["assistant", "memory", "routines"] - [.plugins[] | select(.state == "loaded") | .name] == [])
    and all(.plugins[]; .state == "loaded" or .state == "off")
  ' plugins.json > /dev/null; then
    "${isolated[@]}" "$pi_roam" config check > check || { cat check >&2; exit 1; }
    echo "Every Pi Roam plugin loads"
    exit 0
  fi
done

echo "FAIL: not every plugin loaded within a minute" >&2
jq -r '.plugins[] | select(.state != "loaded" and .state != "off") | "\(.name): \(.state)"' plugins.json >&2 || true
grep -v 'https\?://' log >&2 || true
exit 1
