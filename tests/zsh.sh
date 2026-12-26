#!/usr/bin/env bash
# Smoke test for the modular zsh config (XDG layout).
#
# Builds a sandbox home, links the native files into it, and checks the bootstrap
# chain: ~/.zshenv sets ZDOTDIR, everything else loads from ~/.config/zsh.
# A stub Nix profile stands in for the plugins, so nothing has to be built.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
SANDBOX_HOME="$SANDBOX/home"
mkdir -p "$SANDBOX_HOME"

case "$(uname -s)" in
  Linux)  OS_PACKAGE=linux;  BROWSER_CMD=xdg-open ;;
  Darwin) OS_PACKAGE=darwin; BROWSER_CMD=open ;;
  *) echo "unsupported OS: $(uname -s)" >&2; exit 2 ;;
esac

sources="$REPO_ROOT/dotfiles/zsh"
dest="$SANDBOX_HOME/.config/zsh"
profile="$SANDBOX/profile"
mkdir -p "$dest"
for plugin in fzf-tab/fzf-tab.plugin.zsh oh-my-zsh/lib/git.zsh \
  oh-my-zsh/plugins/{git/git,brew/brew,gradle/gradle}.plugin.zsh \
  zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
  zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
  mkdir -p "$profile/share/${plugin%/*}"
  : > "$profile/share/$plugin"
done
echo 'git_current_branch() { :; }' > "$profile/share/oh-my-zsh/lib/git.zsh"
echo 'compdef _git stub-git=git-push' > "$profile/share/oh-my-zsh/plugins/git/git.plugin.zsh"
ln -s "$sources/bootstrap/.zshenv" "$SANDBOX_HOME/.zshenv"
for source in "$sources/common/".z* "$sources/common/"*.zsh "$sources/$OS_PACKAGE/"*.zsh; do
  ln -s "$source" "$dest/"
done

# The caller's shell exports XDG_*, ZDOTDIR and DOCKER_CONFIG; a fresh login
# would not.
sandbox_env=(env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u XDG_STATE_HOME \
                -u XDG_CACHE_HOME -u XDG_BIN_HOME -u ZDOTDIR -u BROWSER \
                -u DOCKER_CONFIG HOME="$SANDBOX_HOME" \
                __NIXOS_SET_ENVIRONMENT_DONE=1 NIX_PROFILES="$SANDBOX/empty $profile")

# zval <zsh flags> <zsh expression>: the expression's value in a fresh sandboxed
# shell. A marker separates it from any startup noise; a failing shell prints
# a status that no check expects.
zval() {
  local out
  if out="$("${sandbox_env[@]}" zsh "$1" "print -r -- \"VALUE:$2\"" 2>/dev/null)"; then
    sed -n 's/^VALUE://p' <<< "$out"
  else
    echo "zsh exited $?"
  fi
}

failures=0
check() { # check <description> <expected> <actual>
  if [[ "$2" == "$3" ]]; then
    echo "PASS: $1"
  else
    echo "FAIL: $1 — expected [$2] got [$3]" >&2
    failures=$((failures + 1))
  fi
}

check "non-interactive shell sets ZDOTDIR" "$SANDBOX_HOME/.config/zsh" "$(zval -c '$ZDOTDIR')"
check "non-interactive shell chains \$ZDOTDIR/.zshenv" "$SANDBOX_HOME/.local/state" \
      "$(zval -c '$XDG_STATE_HOME')"
check "login shell sets ZDOTDIR" "$SANDBOX_HOME/.config/zsh" "$(zval -lc '$ZDOTDIR')"
check "interactive shell loads the alias module" 1 "$(zval -ic '$+aliases[v]')"
check "interactive shell loads plugins from a Nix profile, completions included" _git \
      "$(zval -ic '${_comps[stub-git]}')"
check "interactive shell defines the branch helper the git aliases call" 1 \
      "$(zval -ic '$+functions[git_current_branch]')"
check "interactive shell keeps history in the state home" \
      "$SANDBOX_HOME/.local/state/zsh/history" "$(zval -ic '$HISTFILE')"
check "interactive shell sources the $OS_PACKAGE extra" "$BROWSER_CMD" "$(zval -ic '$BROWSER')"
check "non-interactive shell keeps Docker's default config dir until it is moved" "" \
      "$(zval -c '$DOCKER_CONFIG')"
mkdir -p "$SANDBOX_HOME/.config/docker"
check "non-interactive shell points Docker at the config home once it exists" \
      "$SANDBOX_HOME/.config/docker" "$(zval -c '$DOCKER_CONFIG')"

if [[ $OS_PACKAGE == linux ]]; then
  ln -s "$sources/thor/rebuild.zsh" "$dest/"
  check "Linux sandbox loads Thor rebuild aliases" "uu-thor && uu-ivaldi" "$(zval -dic '${aliases[uu]}')"
  check "Linux sandbox loads the remote cleanup alias" "ssh -t druce@ivaldi.lan zsh -ic nixgc" \
        "$(zval -dic '${aliases[nixgc-ivaldi]}')"
fi

# nixgc with stubs for sudo, nix-env and nix-collect-garbage. The nix-env stub
# logs argv with %q and lists 15 generations with 3 current, as after a rollback.
stubs="$SANDBOX/stubs"
calls="$SANDBOX/nixgc-calls.log"
mkdir "$stubs"
: > "$calls"
cat > "$stubs/nix-env" <<'EOF'
#!/usr/bin/env bash
printf '[%q]' "$@" >> "$NIXGC_CALLS"; echo >> "$NIXGC_CALLS"
if [[ "$*" == *--list-generations* ]]; then
  for g in {1..15}; do
    current=""
    (( g == 3 )) && current="   (current)"
    printf '%4d   2026-01-%02d 12:00:00%s\n' "$g" "$g" "$current"
  done
fi
EOF
cat > "$stubs/nix-collect-garbage" <<'EOF'
#!/usr/bin/env bash
echo '[nix-collect-garbage]' >> "$NIXGC_CALLS"
EOF
cat > "$stubs/nix-store" <<'EOF'
#!/usr/bin/env bash
echo "[nix-store $*]" >> "$NIXGC_CALLS"
EOF
chmod +x "$stubs"/*

# nixgc is defined only when nix-env is on PATH at startup.
"${sandbox_env[@]}" PATH="$stubs:$PATH" NIXGC_CALLS="$calls" \
  NIXGC_STUBS="$stubs" zsh -ic '
    function sudo {
      case "$1" in
        nix-env|nix-collect-garbage|nix-store) "$NIXGC_STUBS/$1" "${@:2}" ;;
        *) return 1 ;;
      esac
    }
    nixgc
  ' >/dev/null 2>&1 || true

check "nixgc keeps 10 generations including the current one" \
      "[-p][/nix/var/nix/profiles/system][--delete-generations][1][2][4][5][6]" \
      "$(sed -n '/--delete-generations/p' "$calls")"
check "nixgc collects garbage, then links duplicates" \
      "[nix-collect-garbage][nix-store --optimise]" "$(tail -n 2 "$calls" | tr -d '\n')"

if (( failures )); then
  echo "$failures check(s) FAILED"
  exit 1
fi
echo "all checks passed"
