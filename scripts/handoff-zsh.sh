#!/usr/bin/env bash
# One-time handoff on Thor, from a shell that stays open during the switch.
set -euo pipefail

cd "$(dirname "$0")/.."
fail() { echo "Handoff stopped: $*" >&2; exit 1; }
[[ $(id -un) == druce && $(hostname -s) == Thor ]] || fail 'run as Druce on Thor'
systemctl is-active --quiet fleet-dotfiles-druce.service || fail 'activate phase 5b first'
record="$HOME/.local/state/everything-nix/ownership.json"
files=(
  common/.zshenv
  common/.config/zsh/{.zshenv,.zprofile,.zshrc,alias.zsh,completion.zsh}
  common/.config/zsh/{env.zsh,history.zsh,plugin.zsh,tool.zsh}
  linux/.config/zsh/linux.zsh
)
cli=(.config/{starship.toml,fastfetch/config.jsonc,btop/themes/catppuccin_mocha.theme})
if [[ ${1:-} == --verify ]]; then
  jq -e '.version == 1 and .seeds == [] and (.links | length) == 15' "$record" >/dev/null ||
    fail 'expected 15 managed links'
  for target in "${cli[@]}" "${files[@]#*/}" .config/zsh/rebuild.zsh; do
    link="$HOME/$target"
    src=$(jq -er --arg key "$target" '.links[$key] | select(length == 1) | .[0]' "$record") ||
      fail "missing ownership entry: $target"
    [[ -f $link && $src == /nix/store/* && $(readlink "$link") == "$src" ]] ||
      fail "unexpected link: $link"
    case "$target" in
      .zshenv|.config/zsh/.zshrc|.config/zsh/alias.zsh|.config/zsh/rebuild.zsh) ;;
      .config/zsh/*) cmp "$link" "$link.stow-5c" || fail "content changed: $link" ;;
    esac
  done
  echo "All 15 links verified"
  exit 0
fi
[[ $# == 0 ]] || fail 'usage: bash scripts/handoff-zsh.sh [--verify]'
[[ -f $record && ! -L $record ]] && jq -e '
  .version == 1 and .seeds == [] and (.links | keys) == [
    ".config/btop/themes/catppuccin_mocha.theme",
    ".config/fastfetch/config.jsonc",
    ".config/starship.toml"
  ]' "$record" >/dev/null || fail 'expected the phase 5b ownership record'

for target in "${cli[@]}"; do
  [[ -f $HOME/$target && $(readlink "$HOME/$target") == "$(jq -er --arg key "$target" '.links[$key][0]' "$record")" ]] ||
    fail "phase 5b link changed: $target"
done

for dir in .config .config/zsh; do
  [[ -d "$HOME/$dir" && ! -L "$HOME/$dir" ]] || fail "unsafe parent: $dir"
done
extra="$HOME/.config/zsh/rebuild.zsh"
[[ ! -e $extra && ! -L $extra ]] || fail "unexpected file: $extra"

check_link() {
  local file=$1 link="$HOME/${1#*/}"
  [[ -L $link && $link -ef "$HOME/.dotfiles/$file" ]] || fail "not the expected Stow link: $link"
  [[ ! -e $link.stow-5c && ! -L $link.stow-5c ]] || fail "backup exists: $link.stow-5c"
  git -C "$HOME/.dotfiles" show "08cdcd2adeb9880813e05b051c235b2d0002f74d:$file" |
    cmp "$link" - || fail "source changed since import: $link"
}

for file in "${files[@]}"; do check_link "$file"; done
for file in "${files[@]}"; do
  check_link "$file"
  link="$HOME/${file#*/}"
  mv -nT "$link" "$link.stow-5c" || fail "could not move $link; inspect earlier backups"
  [[ ! -e $link && ! -L $link && -L $link.stow-5c ]] || fail "check backup: $link"
done
echo "Ready for Thor switch"
