# AGENTS.md

Dendritic Nix flake for Thor (NixOS desktop) and Ivaldi (NixOS server),
including Druce's dotfiles. Odin's retired macOS configuration is on the
`odin` branch. Human install and rebuild steps live in `docs/<host>.md`,
dotfile use in `docs/dotfiles.md`; `README.md` states only what the repository
is.

## Safety

- Never run `nixos-rebuild`, `disko`, `reboot`, or anything else that
  activates a configuration or restarts services, and never use `sudo` for
  system changes; hand those commands to the user.
- Verify with `nix eval`, `nix flake check --no-build`, and the suites in
  `tests/`, which use disposable homes. Never run `scripts/dotfiles.py`
  against a real home.
- The repository is public and the Nix store is world-readable: no
  credentials or application state in `dotfiles/`.

## Layout

Every `.nix` file under `modules/` is a flake-parts module auto-imported by
[import-tree](https://github.com/denful/import-tree)
([dendritic](https://github.com/mightyiam/dendritic)). Modules contribute to
shared options and never import one another.

| Path | Holds |
| --- | --- |
| `modules/hosts.nix` | The only `nixosSystem` calls: base, machine, accounts |
| `modules/machines/<host>/` | Identity (`host.nix`), hardware, disks, monitors, host-only users and services |
| `modules/platforms/nixos/` | Defaults for every NixOS host (`nixos.base`) |
| `modules/profiles/` | Role defaults (`nixos.profiles.<name>`) |
| `modules/features/` | Opt-in capabilities (`nixos.features.<name>`) |
| `modules/users/<name>/` | Account, personal packages and dotfile selections (`users.<name>.<part>`) |
| `modules/packages.nix` | Package groups and overrides (`packageSets`), as functions of the host's `pkgs` |
| `packages/<name>/` | Packages that no input provides, not auto-imported |
| `modules/dotfiles/`, `scripts/dotfiles.py` | Dotfile options, service and installer |
| `dotfiles/<app>/` | Native configuration files, not auto-imported |
| `modules/flake/` | Checks, dev shell, formatter, systems |

## Rules

- A machine's `host.nix` selects profiles, features and user environments with
  `lib.mkMerge`. Select a feature once, on the host, never from a profile:
  a second selection declares its options twice.
- Feature parameters live under `fleet.<feature>`. Machine-local ones have no
  default.
- Host modules are functions, so the system constructor injects `pkgs`;
  flake-parts has none at module top level. Never pass `specialArgs`.
- External NixOS modules (disko, agenix) join through `config.nixos.modules`.
- Share what a second consumer needs, and never make one machine inherit
  another (ADR 14).
- Dotfiles are read-only links, or `writable` copies seeded once when an
  application rewrites them. Update the expected list in
  `tests/dotfiles.nix` with every change. No Home Manager or Stow (ADR 15).

## Inputs

- `nixpkgs` (`nixos-26.05`): Ivaldi and per-system tools; agenix follows it.
- `nixpkgs-unstable` (`nixos-unstable`): Thor and the dev shell.
- `agent-kit` (private, `main` branch): `agentik`, on both hosts; fetching it
  needs a GitHub token (`docs/thor.md`).

## Conventions

- `system.stateVersion` is set at install and never changed.
- Record non-obvious decisions and constraints as ADRs in `docs/adr/`, not
  as code comments.
- Commit only when asked, staging files by path, as Conventional Commits:
  `type: subject`, imperative, lowercase, no trailing period, at most 72
  characters.

## Verification

New files are invisible to the flake until tracked or added with `git add -N`.

```sh
nix fmt
nix flake check --no-build
nix eval --impure --json --expr 'import ./tests/dotfiles.nix (builtins.getFlake (toString ./.))'
python3 -I -B tests/dotfiles.py   # the installer
bash tests/zsh.sh                 # after changing dotfiles/zsh
bash tests/niri.sh                # after changing dotfiles/niri; needs niri
bash tests/hyprland.sh            # after changing dotfiles/hypr; needs Hyprland
bash tests/pi-roam.sh "$(nix build --no-link --print-out-paths .#pi-roam)/bin/pi-roam" <pid-mono checkout>  # after changing pi-roam.json
nix build -L .#checks.x86_64-linux.pi-roam-vm  # after changing pi-roam.nix; needs KVM
```

CI runs the flake check, the dotfile evaluation and the installer suite, on
x86_64-linux only.
The `<host>-supported-packages` checks reject packages that do not support the
host's OS.

For a refactor, evaluate `scripts/host-snapshot.nix` before and after in Bash,
and explain every difference. No output counts only if the exit status is 0:

```bash
set -o pipefail
out=$(mktemp -d)
snapshot() {
  nix eval --impure --json --expr \
    "import ./scripts/host-snapshot.nix (builtins.getFlake \"$1\")" | jq -S .
}
snapshot "git+file://$PWD?rev=$(git rev-parse HEAD)" > "$out/before.json" &&
  snapshot "$PWD" > "$out/after.json" &&
  diff -u "$out/before.json" "$out/after.json"
```

## Adding a NixOS host

1. Add `modules/machines/<name>/host.nix` with its `deferredModule` option,
   identity and selections, plus `hardware.nix` and `disk.nix` (TODO device
   placeholder).
2. Copy a composition block in `modules/hosts.nix` and choose its accounts.
3. Add the host to the expected list in `tests/dotfiles.nix`.
4. If it needs secrets, add an agenix identity and a TODO key to
   `secrets/secrets.nix`.

## Agent skills

### Issue tracker

Local beads database in stealth mode (`bd`, Thor only). See
`docs/agents/issue-tracker.md`.

### Triage labels

The label vocabulary for tracker states and item types. See
`docs/agents/triage-labels.md`.
