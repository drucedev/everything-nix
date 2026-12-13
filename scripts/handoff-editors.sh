#!/usr/bin/env bash
# One-time phase 5d handoff. Run as Druce, not from activation.
set -euo pipefail

cd "$(dirname "$0")/.."
fail() { echo "Handoff stopped: $*" >&2; exit 1; }
[[ $(id -un) == druce && $(hostname -s) == Thor ]] || fail 'run as Druce on Thor'
systemctl is-active --quiet fleet-dotfiles-druce.service || fail 'check the dotfile service'
record="$HOME/.local/state/everything-nix/ownership.json"
[[ -f $record && ! -L $record ]] || fail 'missing ownership record'

links=(
  nvim/init.lua
  nvim/lua/config/{autocmds,keymaps,lazy,options}.lua
  nvim/lua/plugins/{colorscheme,mini}.lua
  zed/debug.json
)
seeds=(btop/btop.conf cliamp/config.toml gh/config.yml nvim/lazy-lock.json zed/settings.json)
files=("${links[@]}" "${seeds[@]}")
for dir in .config .config/{btop,cliamp,gh,nvim,nvim/lua,nvim/lua/config,nvim/lua/plugins,zed}; do
  [[ -d "$HOME/$dir" && ! -L "$HOME/$dir" ]] || fail "unsafe parent: $dir"
done

verify_links() {
  local expected=$1 target link src
  jq -e --argjson count "$expected" '
    .version == 1 and (.links | length) == $count and
    all(.links[]; type == "array" and length == 1)
  ' "$record" >/dev/null || fail "expected $expected managed links"
  while IFS= read -r target; do
    link="$HOME/$target"
    src=$(jq -er --arg key "$target" '.links[$key][0]' "$record")
    [[ -f $link && $src == /nix/store/* && $(readlink "$link") == "$src" ]] ||
      fail "managed link changed: $link"
  done < <(jq -r '.links | keys[]' "$record")
}

if [[ ${1:-} == --verify ]]; then
  verify_links 23
  jq -e '.seeds | length == 5' "$record" >/dev/null || fail 'expected five seeds'
  for file in "${links[@]}"; do
    jq -e --arg key ".config/$file" '.links | has($key)' "$record" >/dev/null ||
      fail "unrecorded link: $file"
  done
  for file in "${seeds[@]}"; do
    jq -e --arg key ".config/$file" '.seeds | index($key) != null' "$record" >/dev/null ||
      fail "unrecorded seed: $file"
    path="$HOME/.config/$file"
    [[ -f $path && ! -L $path && -w $path ]] || fail "not a writable copy: $file"
  done
  for file in "${files[@]}"; do
    cmp "$HOME/.config/$file" "dotfiles/$file" || fail "content differs: $file"
  done
  echo "Verified 23 managed links and 5 writable copies"
  exit 0
fi

[[ $# == 0 ]] || fail 'usage: bash scripts/handoff-editors.sh [--verify]'
verify_links 15
jq -e '.seeds == []' "$record" >/dev/null || fail 'expected no previous seeds'
check_link() {
  local file=$1 link="$HOME/.config/$1"
  [[ -L $link && $link -ef "$HOME/.dotfiles/common/.config/$file" ]] ||
    fail "not the expected Stow link: $link"
  [[ ! -e $link.stow-5d && ! -L $link.stow-5d ]] || fail "backup exists: $link.stow-5d"
  cmp "$link" "dotfiles/$file" || fail "preserve local edits before proceeding: $file"
}

for file in "${files[@]}"; do check_link "$file"; done
for file in "${files[@]}"; do
  check_link "$file"
  link="$HOME/.config/$file"
  mv -nT "$link" "$link.stow-5d" || fail "could not move $link; inspect earlier backups"
  [[ ! -e $link && ! -L $link && -L $link.stow-5d ]] || fail "check backup: $link"
done
echo "Ready for Thor switch"
