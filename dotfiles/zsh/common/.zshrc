# Explicit source order — plugins need the completion system, fzf's Tab binding
# wraps fzf-tab's, then come aliases and platform-specific extras.
for module in env completion plugin history tool alias; do
  source "$ZDOTDIR/$module.zsh"
done

extra="$ZDOTDIR/${(L)$(uname -s)}.zsh"
[[ -f $extra ]] && source "$extra"
unset extra

if [[ -f "$ZDOTDIR/rebuild.zsh" ]]; then
  source "$ZDOTDIR/rebuild.zsh"
fi
