#!/usr/bin/env bash
# One-time owner action on Thor. Do not invoke from system activation.
set -euo pipefail

cd "$(dirname "$0")/.."
fail() { echo "Handoff stopped: $*" >&2; exit 1; }

[[ $(id -un) == druce && $(hostname -s) == Thor ]] || fail 'run as Druce on Thor'
systemctl is-active --quiet fleet-dotfiles-druce.service || fail 'activate phase 5a first'
record="$HOME/.local/state/everything-nix/ownership.json"
if [[ -e $record || -L $record ]]; then
  [[ -f $record && ! -L $record ]] && jq -e '.version == 1 and .links == {} and .seeds == []' "$record" >/dev/null ||
    fail 'expected an empty phase 5a ownership record'
fi
files=(starship.toml fastfetch/config.jsonc btop/themes/catppuccin_mocha.theme)
for dir in .config .config/fastfetch .config/btop .config/btop/themes; do
  [[ -d "$HOME/$dir" && ! -L "$HOME/$dir" ]] || fail "unsafe parent: $dir"
done

check_link() {
  local file=$1 link="$HOME/.config/$1" src="dotfiles/$1"
  if [[ $file == starship.toml ]]; then src=dotfiles/starship/starship.toml; fi
  [[ -L $link && $link -ef "$HOME/.dotfiles/common/.config/$file" ]] ||
    fail "not the expected Stow link: $link"
  [[ ! -e $link.stow-5b && ! -L $link.stow-5b ]] || fail "backup exists: $link.stow-5b"
  cmp "$link" "$src" || fail "source changed: $link"
}

for file in "${files[@]}"; do check_link "$file"; done
for file in "${files[@]}"; do
  check_link "$file"
  link="$HOME/.config/$file"
  mv -nT "$link" "$link.stow-5b" || fail "could not move $link; inspect earlier backups"
  [[ ! -e $link && ! -L $link && -L $link.stow-5b ]] || fail "check backup: $link"
done
echo "Ready for Thor switch"
