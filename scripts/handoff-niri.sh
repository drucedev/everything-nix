#!/usr/bin/env bash
# One-time handoff of Thor's Niri config. Stay logged in until it is verified.
set -euo pipefail

cd "$(dirname "$0")/.."
fail() { echo "Handoff stopped: $*" >&2; exit 1; }
[[ $(id -un) == druce && $(hostname -s) == Thor ]] || fail 'run as Druce on Thor'
record="$HOME/.local/state/everything-nix/ownership.json"
[[ -f $record && ! -L $record ]] || fail 'missing ownership record'

# config.kdl goes first: Niri ignores a missing main config but reloads when an
# include disappears.
files=(config.kdl cfg/{animation,autostart,display,input,keybinds,layout,misc,rules}.kdl)
niri="$HOME/.config/niri"
for dir in "$HOME/.config" "$niri" "$niri/cfg"; do
  [[ -d $dir && ! -L $dir ]] || fail "unsafe parent: $dir"
done

check_state() {
  local target src
  jq -e --argjson count "$1" '
    .version == 1 and (.links | length) == $count and (.seeds | length) == 8 and
    all(.links[]; type == "array" and length == 1)
  ' "$record" >/dev/null || fail "expected $1 managed links and 8 seeds"
  while IFS= read -r target; do
    src=$(jq -er --arg key "$target" '.links[$key][0]' "$record")
    [[ -f $HOME/$target && $src == /nix/store/* && $(readlink "$HOME/$target") == "$src" ]] ||
      fail "managed link changed: $target"
  done < <(jq -r '.links | keys[]' "$record")
}

source_for() {
  case "$1" in
    cfg/display.kdl) echo dotfiles/niri/outputs/thor.kdl ;;
    *) echo "dotfiles/niri/$1" ;;
  esac
}

is_stow_link() {
  [[ -L $1 && $1 -ef "$HOME/.dotfiles/linux/.config/niri/$2" ]]
}

# Works from a text console, after a partial handoff or a rollback.
if [[ ${1:-} == --restore ]]; then
  jq -e '.links | keys | any(startswith(".config/niri/")) | not' "$record" >/dev/null ||
    fail 'Nix still manages Niri files; roll back to phase 5e first'
  for file in "${files[@]}"; do
    link="$niri/$file"
    is_stow_link "$link" "$file" && continue
    is_stow_link "$link.stow-5f" "$file" || fail "no usable backup: $link.stow-5f"
    [[ ! -e $link && ! -L $link ]] || [[ $file == config.kdl && -f $link && ! -L $link ]] ||
      fail "unexpected file: $link"
  done
  for file in "${files[@]:1}" config.kdl; do
    link="$niri/$file"
    is_stow_link "$link" "$file" && continue
    if [[ -e $link ]]; then
      # Niri writes a default config when a session starts without one.
      kept="$link.generated-$(date +%s)"
      mv -nT "$link" "$kept"
      echo "Kept the unexpected config as $kept"
    fi
    mv -nT "$link.stow-5f" "$link"
    is_stow_link "$link" "$file" || fail "could not restore: $link"
  done
  niri validate -c "$niri/config.kdl"
  echo 'Restored the Stow links'
  exit 0
fi

systemctl is-active --quiet fleet-dotfiles-druce.service || fail 'check the dotfile service'
if [[ ${1:-} == --verify ]]; then
  check_state 42
  for file in "${files[@]}"; do
    jq -e --arg key ".config/niri/$file" '.links | has($key)' "$record" >/dev/null ||
      fail "unrecorded link: $file"
    cmp "$niri/$file" "$(source_for "$file")" || fail "content differs: $file"
  done
  niri validate -c "$niri/config.kdl"
  echo 'Verified 42 managed links and 8 seeds'
  exit 0
fi

[[ $# == 0 ]] || fail 'usage: bash scripts/handoff-niri.sh [--verify|--restore]'
check_state 33
[[ ! -e /etc/niri/config.kdl ]] || fail 'Niri would fall back to /etc/niri/config.kdl'
bash tests/niri.sh
check_link() {
  local link="$niri/$1"
  is_stow_link "$link" "$1" ||
    fail "not the expected Stow link: $link"
  [[ ! -e $link.stow-5f && ! -L $link.stow-5f ]] || fail "backup exists: $link.stow-5f"
  cmp "$link" "$(source_for "$1")" || fail "preserve local edits before proceeding: $1"
}

for file in "${files[@]}"; do check_link "$file"; done
for file in "${files[@]}"; do
  link="$niri/$file"
  mv -nT "$link" "$link.stow-5f" || fail "could not move $link; inspect earlier backups"
  [[ ! -e $link && ! -L $link && -L $link.stow-5f ]] || fail "check backup: $link"
done
echo "Ready for Thor switch"
