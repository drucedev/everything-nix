# Fleet migration checkpoints

## Phase 0: baseline

Compare against commit `64af33295766b8a0ac0f641aa4445bc1e0ea644e`, not
the currently running systems. From the repository root with the usual
private input access, use Bash to compare evaluations without switching:

```bash
set -o pipefail
out=$(mktemp -d)
rev=64af33295766b8a0ac0f641aa4445bc1e0ea644e
snapshot() {
  nix eval --impure --json --expr \
    "import ./scripts/migration-baseline.nix (builtins.getFlake \"$1\")" |
    jq -S .
}
snapshot "git+file://$PWD?rev=$rev" > "$out/base.json" &&
  snapshot "$PWD" > "$out/current.json" &&
  diff -u "$out/base.json" "$out/current.json"
```

The evaluator reads local paths; it does not activate a configuration.
Keep full output local. Compare package lists including order, users and
groups, enabled system and user service definitions, boot and firewall
settings, desktop defaults and derivations. Enabled definitions are not
a report of running units.

| Host | System package entries | Enabled system service definitions |
| --- | ---: | ---: |
| Thor | 210 | 66 |
| Ivaldi | 177 | 71 |

## Comparison checkpoints

The owner confirmed both rebuilds for phase 0 (`19fae0b`) and phase 1
(`6debb40`). For phase 2 the evaluator also compares disk derivations,
secret filenames, visible program switches, shells, linger, authorized key
hashes, SSH, sudo and Nix trust settings, kernel and NVIDIA configuration,
etc entries, activation script names and tmpfiles. Compare `sortedPackages`
for membership including duplicate counts and `systemPackages` for order.
Always evaluate both revisions with the same script.

The owner confirmed both phase 2 rebuilds (`60075fe`). Use that revision
as the comparison point for phase 3. Evaluate both revisions with the
updated script, which also hashes the generated Zsh configuration.

- Thor: preserve the combined inventory but move 35 packages to Druce's
  profile. Root no longer finds those tools on its default path. Only
  Druce's interactive Zsh gets the rebuild aliases.
- Ivaldi: keep the shell tools, development tools and agent runtime on
  the system path for all accounts. Remove only Cliamp and Proton Pass CLI.
  No new user profile or Zsh changes are expected.

The owner confirmed both phase 3 rebuilds (`6a12879`). Phase 4 must match
that evaluation exactly. Test [the installer](dotfiles.md) in disposable
homes before selecting any real files.

The owner confirmed both phase 4 rebuilds (`669f52c`). Phase 5a adds only
the empty Druce service on each host. Confirm both units are active and
record the Git rollback point before removing individual Stow links.
See [rollback and preflight](dotfiles.md#empty-manifest-rollback-point);
garbage collection can remove old system generations.

The owner confirmed both empty-manifest services active at `c7ca93b`.
Phase 5b selects only Starship, Fastfetch and the btop theme on Thor, from
the unchanged `08cdcd2` import. Ivaldi remains empty. See the
[handoff instructions](dotfiles.md#phase-5b-thor-cli-files).

The owner confirmed Thor's CLI switch at `5a3c944`. Phase 5c adds the
11 common and Linux Zsh files from `08cdcd2` and Thor's rebuild aliases
for Druce. Expect Thor's generated system Zsh configuration to lose its
alias block. Ivaldi remains at the empty rollback checkpoint.

## Dotfile inventory before cutover

Source: `~/.dotfiles` at `08cdcd2adeb9880813e05b051c235b2d0002f74d`.
Use `git -C ~/.dotfiles ls-tree -r --name-only 08cdcd2 -- common linux mac`
for the file list. On Thor, all 49 common and Linux files were linked to
that checkout. The seven Mac destinations were absent. Verify Ivaldi's
actual links independently before migrating; its Stow setup is optional.

| Source | Files | Intended selection |
| --- | ---: | --- |
| common | 26 | Druce's shell, Starship, Neovim, btop, fastfetch and gh; select Zed and Cliamp separately for desktops |
| linux | 23 | Linux Zsh additions separately from Niri, Ghostty, swaylock, environment, desktop defaults, launchers and icons |
| mac | 7 | Darwin Zsh additions, Rex and macOS helpers; defer deployment to Völund |

Phase 5 candidates to confirm before cutover:

- Seed writable Neovim `lazy-lock.json`, btop `btop.conf` (save on exit),
  Zed `settings.json`, GitHub CLI `config.yml`, `mimeapps.list` and
  `user-dirs.dirs` if keeping application edits. Check Cliamp writes first.
- Keep Niri's `cfg/display.kdl` specific to Thor. Preserve executable modes
  for `awww-start`, the macOS helpers and Cliamp launcher.
- Exclude Bilskirnir, agent-kit preferences and the Pi theme. Preserve the
  shell tests and original checkout. Never adopt links implicitly.
- Before unstowing writable files, compare each live file to its imported
  source. Preserve any local edits and confirm the intended seed version.

See ADRs 0014 and 0015 for the target ownership rules.

## Gates

1. Move files and update paths. Require equivalent evaluations.
2. Extract workstation defaults and selectable features. Require equivalent
   evaluations; investigate every derivation difference.
3. Separate personal packages from system capabilities. Record intended
   differences per account, including removing Cliamp from Ivaldi.
4. Verify automatic home-file installation in isolation before enabling it
   for real users. Include conflicts, repeat runs, cleanup and rollback.
5. Transition existing links by application, with owner verification. Leave
   session-critical Niri files until last on Thor. Verify Ivaldi separately.

At each phase, run formatting and evaluation checks, commit only that phase,
then wait for the owner to rebuild and confirm both machines. Compare later
intentional changes with the preceding checkpoint as well as phase 0.
