alias uu-thor='(cd ~/everything-nix && git pull && sudo nixos-rebuild switch --flake .#Thor && agentik update && needs-reboot)'
alias uu-ivaldi='(cd ~/everything-nix && git pull && nixos-rebuild switch --flake .#Ivaldi --target-host druce@ivaldi.lan --ask-sudo-password && ssh agent@ivaldi.lan agentik update && ssh druce@ivaldi.lan needs-reboot)'
alias uu='uu-thor && uu-ivaldi'
alias nixgc-ivaldi='ssh -t druce@ivaldi.lan zsh -ic nixgc'
