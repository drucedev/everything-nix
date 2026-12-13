# Explicit source order — zinit must load before completions compile,
# tool integrations follow, then aliases and platform-specific extras.
for module in env plugin completion history tool alias; do
  source "$ZDOTDIR/$module.zsh"
done

extra="$ZDOTDIR/${(L)$(uname -s)}.zsh"
[[ -f $extra ]] && source "$extra"
unset extra

if [[ -f "$ZDOTDIR/rebuild.zsh" ]]; then
  source "$ZDOTDIR/rebuild.zsh"
fi
