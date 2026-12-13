# AGENTS.md

Dendritic Nix flake for Thor (NixOS desktop) and Ivaldi (NixOS server). Odin
(x86_64-darwin) is retired; its configuration lives on the `odin` branch.
Human install and rebuild steps live in `docs/<host>.md`;
`README.md` states only what the repository is.

## Safety

Verify with non-activating evaluation only: `nix eval` and
`nix flake check --no-build`. Never run `nixos-rebuild`,
`disko`, `reboot`, or anything that activates a configuration or restarts
services, and never use `sudo` for system changes; hand those commands to the
user.

## Architecture

Every file under `modules/` is a flake-parts module auto-imported by
[import-tree](https://github.com/denful/import-tree)
([dendritic](https://github.com/mightyiam/dendritic)). Modules contribute to
shared options and never import one another.

- `modules/hosts.nix` alone calls `nixosSystem`, composing the
  `deferredModule`s `<class>.base`, `<class>.<host>`, and the user modules.
  Never pass `specialArgs`.
- Machine settings live in `modules/machines/<host>/`, shared NixOS defaults
  in `modules/platforms/nixos/`, and per-system tooling in `modules/flake/`.
- Select deferred modules from `config.nixos.profiles` and
  `config.nixos.features` in the machine's `host.nix` with `lib.mkMerge`.
  Select features only once, directly on the host, never from a profile.
  Set machine-local parameters under `fleet.<feature>` without shared
  defaults. Keep the base in `hosts.nix`.
- Host modules are functions so the system constructor injects `pkgs`;
  flake-parts provides no `pkgs` at module top level.
- disko and agenix join every NixOS eval through `config.nixos.modules`.
- Shared users live in `modules/users/<name>/`. Compose the account in
  `hosts.nix` and select personal environments in each machine's `host.nix`.
  Keep host-only users in the machine. Define package sets and overrides in
  `modules/packages.nix`; resolve them with the host's `pkgs`.
- Stow owns existing links until explicit handoff. Native sources live in
  `dotfiles/`, outside automatic module discovery. The installer lives in
  `modules/dotfiles/` and `scripts/dotfiles.py`; fixtures are in `tests/`.
  See `docs/dotfiles.md` before selecting files. Keep Home Manager out.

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

```sh
nix fmt
nix flake check --no-build
```

New files are invisible to the flake until tracked or added with `git add -N`.
CI evaluates x86_64-linux only; the automatic
`<host>-supported-packages` checks reject packages whose platforms do not match
the host OS. For refactors, compare evaluated behaviour before and after:
system package names, important option values, and the `drvPath`s of
devShells, checks, and the formatter.

## Adding a host

Add `modules/machines/<name>/host.nix` with its `deferredModule` option and host
identity; the base is composed only in `hosts.nix`. For NixOS, add
`hardware.nix` and `disk.nix` (TODO device placeholder) under
`modules/machines/<name>/`. Wire it in `hosts.nix` by copying the matching
composition block, and add an agenix identity and TODO key to
`secrets/secrets.nix` when needed.

## Agent skills

### Issue tracker

Local beads database in stealth mode (`bd`, Thor only). See
`docs/agents/issue-tracker.md`.

### Triage labels

The label vocabulary for tracker states and item types. See
`docs/agents/triage-labels.md`.
