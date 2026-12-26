# Extras shared by both Macs: Odin (nix-darwin) and Völund (Homebrew)

export BROWSER=open

if (( $+commands[brew] )); then
  export HOMEBREW_CLEANUP_MAX_AGE_DAYS=30
  load_plugin oh-my-zsh/plugins/brew/brew.plugin.zsh
fi

# Homebrew's rustup is keg-only; put its toolchain proxies (cargo, rustc…)
# on PATH ahead of any other Rust install
[[ -d $HOMEBREW_PREFIX/opt/rustup/bin ]] && path=("$HOMEBREW_PREFIX/opt/rustup/bin" $path)
load_plugin oh-my-zsh/plugins/gradle/gradle.plugin.zsh

# Full system upgrade. With nix-darwin: pull the latest everything-nix (CI
# bumps flake.lock daily) and rebuild. Otherwise brew update && upgrade.
if (( $+commands[darwin-rebuild] )); then
  alias uu='(cd ~/everything-nix && git pull && sudo darwin-rebuild switch --flake .#$(uname -n))'
else
  alias uu='bubu'
fi

# Colima's Docker socket (under XDG_CONFIG_HOME, since that is set). The
# docker CLI finds it via its context, but jooq-docker only reads DOCKER_HOST.
# Testcontainers bind-mounts the socket into Ryuk, so it needs the VM path.
if (( $+commands[colima] )); then
  export DOCKER_HOST="unix://$XDG_CONFIG_HOME/colima/default/docker.sock"
  export TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE=/var/run/docker.sock
fi
