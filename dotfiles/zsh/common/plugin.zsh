# Plugins from nixpkgs; must run after completion.zsh, as the git plugin calls compdef

# load_plugin <file under a Nix profile's share directory>
load_plugin() {
  local matches=(${^${=NIX_PROFILES}}/share/$1(N))
  if (( $#matches )); then
    source "$matches[1]"
  else
    print -u2 "zsh: plugin not found in any Nix profile: $1"
  fi
}

load_plugin fzf-tab/fzf-tab.plugin.zsh
load_plugin oh-my-zsh/lib/git.zsh # git_current_branch, which the git aliases call
load_plugin oh-my-zsh/plugins/git/git.plugin.zsh
load_plugin zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
load_plugin zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
