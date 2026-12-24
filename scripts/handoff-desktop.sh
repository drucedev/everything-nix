#!/usr/bin/env bash
# One-time handoff of Thor's desktop session files (not the Niri config).
set -euo pipefail

cd "$(dirname "$0")/.."
fail() { echo "Handoff stopped: $*" >&2; exit 1; }
[[ $(id -un) == druce && $(hostname -s) == Thor ]] || fail 'run as Druce on Thor'
systemctl is-active --quiet fleet-dotfiles-druce.service || fail 'check the dotfile service'
record="$HOME/.local/state/everything-nix/ownership.json"
[[ -f $record && ! -L $record ]] || fail 'missing ownership record'

links=(
  .config/{ghostty/config,swaylock/config,environment.d/android.conf}
  .local/bin/awww-start
  .local/share/applications/{cliamp,x,zenmoney}.desktop
  .local/share/icons/hicolor/256x256/apps/zenmoney.png
  .local/share/icons/hicolor/scalable/apps/{cliamp,x}.svg
)
seeds=(.config/{mimeapps.list,user-dirs.dirs,user-dirs.locale})
files=("${links[@]}" "${seeds[@]}")
for file in "${files[@]}"; do
  dir=${file%/*}
  while [[ $dir != . ]]; do
    [[ -d $HOME/$dir && ! -L $HOME/$dir ]] || fail "unsafe parent: $dir"
    dir=$(dirname "$dir")
  done
done

check_state() {
  local target src
  jq -e --argjson count "$1" --argjson copies "$2" '
    .version == 1 and (.links | length) == $count and (.seeds | length) == $copies and
    all(.links[]; type == "array" and length == 1)
  ' "$record" >/dev/null || fail "expected $1 managed links and $2 seeds"
  while IFS= read -r target; do
    src=$(jq -er --arg key "$target" '.links[$key][0]' "$record")
    [[ -f $HOME/$target && $src == /nix/store/* && $(readlink "$HOME/$target") == "$src" ]] ||
      fail "managed link changed: $target"
  done < <(jq -r '.links | keys[]' "$record")
}

source_for() {
  case "$1" in
    .local/bin/awww-start) echo dotfiles/awww/awww-start ;;
    .local/share/*) echo "dotfiles/launchers/${1#.local/share/}" ;;
    .config/*/*) echo "dotfiles/${1#.config/}" ;;
    .config/*) echo "dotfiles/xdg/${1#.config/}" ;;
  esac
}

if [[ ${1:-} == --verify ]]; then
  check_state 33 8
  for file in "${links[@]}"; do
    jq -e --arg key "$file" '.links | has($key)' "$record" >/dev/null ||
      fail "unrecorded link: $file"
  done
  for file in "${seeds[@]}"; do
    jq -e --arg key "$file" '.seeds | index($key) != null' "$record" >/dev/null ||
      fail "unrecorded seed: $file"
    [[ -f $HOME/$file && ! -L $HOME/$file && -w $HOME/$file ]] || fail "not writable: $file"
  done
  for file in "${files[@]}"; do
    cmp "$HOME/$file" "$(source_for "$file")" || fail "content differs: $file"
  done
  [[ -x $HOME/.local/bin/awww-start ]] || fail 'awww-start is not executable'
  echo 'Verified 33 managed links and 8 seeds'
  exit 0
fi

[[ $# == 0 ]] || fail 'usage: bash scripts/handoff-desktop.sh [--verify]'
check_state 23 5
[[ -x dotfiles/awww/awww-start ]] || fail 'awww-start source is not executable'
check_link() {
  local link="$HOME/$1"
  [[ -L $link && $link -ef "$HOME/.dotfiles/linux/$1" ]] || fail "not the expected Stow link: $link"
  [[ ! -e $link.stow-5e && ! -L $link.stow-5e ]] || fail "backup exists: $link.stow-5e"
  cmp "$link" "$(source_for "$1")" || fail "preserve local edits before proceeding: $1"
}

for file in "${files[@]}"; do check_link "$file"; done
for file in "${files[@]}"; do
  check_link "$file"
  link="$HOME/$file"
  mv -nT "$link" "$link.stow-5e" || fail "could not move $link; inspect earlier backups"
  [[ ! -e $link && ! -L $link && -L $link.stow-5e ]] || fail "check backup: $link"
done
echo "Ready for Thor switch"
