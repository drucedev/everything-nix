# System-managed home files

Thor selects [CLI files](../modules/users/druce/cli-files.nix) for Druce.
Ivaldi still has an empty manifest. No files are selected for the agent.
File selections are independent of who owns the corresponding packages.

## Phase 5b: Thor CLI files

Only Starship, Fastfetch and the btop theme change hands. Keep the writable
`btop.conf` and every other Stow link intact. Do not unstow a whole package
or run Stow on `common` again during the migration.

For an existing Thor installation, close btop and use this sequence as
Druce from the repository root. Build first so a build or fetch failure
leaves the links untouched. Keep the checkout unchanged and do not use
`uu-thor` or `uu` here: those aliases pull before switching.

```sh
sudo nixos-rebuild build --flake .#Thor &&
  bash scripts/handoff-cli.sh &&
  sudo nixos-rebuild switch --flake .#Thor
```

The script compares all three live Stow sources with this checkout before
moving the links to adjacent `.stow-5b` names. It leaves the original
checkout untouched. Verify the service and compare each new link with its
backup from Bash:

```bash
(
  set -e
  systemctl is-active fleet-dotfiles-druce.service
  for f in starship.toml fastfetch/config.jsonc btop/themes/catppuccin_mocha.theme; do
    link="$HOME/.config/$f"
    [[ $(readlink "$link") == /nix/store/* ]] || exit 1
    cmp "$link" "$link.stow-5b"
  done
  echo "CLI handoff verified"
)
```

Keep backups until verification. If the script stops partway before
switching, restore only the links already moved before retrying. If the
switch started, first return to the empty-manifest generation at
`c7ca93b`. Confirm the service is active and the ownership record is
absent or has an empty `links` object. For each moved link, check that its
original name is absent (including dangling symlinks), then restore it with
`mv -nT "$link.stow-5b" "$link"` and verify its target with `readlink`.
Never overwrite an intervening file.

## Empty-manifest rollback point

Before the first switch, run this as Druce on each host. Stop if it does
not print `ready`. The installer rejects symlinked parent directories and
an empty manifest retires links listed in an existing ownership record.

```sh
state="$HOME/.local/state/everything-nix"
test ! -L "$HOME/.local" && test ! -L "$HOME/.local/state" &&
  test ! -L "$state" && test ! -e "$state/ownership.json" &&
  test ! -L "$state/ownership.json" && echo ready
```

After switching, check on each machine as Druce:

```sh
systemctl is-active fleet-dotfiles-druce.service
readlink -f /run/current-system
```

An active unit with an empty manifest creates the private state directory
but need not write an ownership file. Record the system path and Git
revision. For one group, return to its preceding checkpoint. For a full
exit, use the phase 5a commit with empty manifests. Neither restores Stow
links or writable copies automatically.

Avoid `nixgc` during migration: it retains only ten system generations.
Ivaldi also garbage-collects generations older than seven days. If the
generation is gone, rebuild from the corresponding Git revision and its
locked inputs. Use a clean checkout of that revision, not a reset of
your working tree. Keep ownership format version 1 throughout phase 5:
an older installer rejects unknown versions rather than removing links.

Before each handoff inspect parent directories for folded Stow links
and compare the group's live sources with the import using
`git -C ~/.dotfiles diff 08cdcd2 -- <paths>`. Record the revision used.

## Imported files

The 56 tracked native files in `dotfiles/` come from
[drucedev/dotfiles at 08cdcd2](https://github.com/drucedev/dotfiles/tree/08cdcd2adeb9880813e05b051c235b2d0002f74d).
The original checkout retains its history. The import is a snapshot, not
a live mirror. Recheck changes there before handing off each group.

- `zsh/bootstrap/` supplies the home-level entry point; `zsh/common/` and
  the platform directory supply the XDG files.
- `niri/outputs/thor.kdl` belongs only to Thor. Its eventual destination is
  `.config/niri/cfg/display.kdl`.
- `launchers/` mirrors Linux desktop entries and icons under `.local/share/`;
  `darwin/` mirrors Mac helpers under `.local/`. Mac deployment is deferred.
- The adapted `tests/zsh.sh` links just the shell files into a temporary
  home and stubs Zinit and Nix garbage collection. It does not need Stow.

## Verify without switching

From the repository root, evaluate the synthetic declarations on both
channels. This checks service ownership and rejection of invalid manifests.

```sh
nix eval --impure --json --expr 'import ./tests/dotfiles.nix (builtins.getFlake (toString ./.))'
```

As a normal user, run the filesystem suite. It creates temporary homes and
sources, never uses your home directory and needs no running services.

```sh
python3 -I -B tests/dotfiles.py -v
```

## Selecting files

A user environment can contribute a list to the NixOS configuration. For
example, a module under
`modules/users/druce/` could declare:

```nix
fleet.dotfiles.users.druce = [
  {
    target = ".config/starship.toml";
    source = ../../../dotfiles/starship/starship.toml;
  }
  {
    target = ".config/nvim/lazy-lock.json";
    source = ../../../dotfiles/nvim/lazy-lock.json;
    writable = true;
  }
];
```

Use regular files only, never secrets. Each target is relative to the
account home. Two declarations cannot own the same destination or a parent
of another file. Do not select files controlled by agent-kit or Bilskirnir.

## Switching and recovery

NixOS includes a manifest and immutable sources in the system generation.
The `fleet-dotfiles-<user>.service` oneshot runs as the named user at boot
and when its definition changes on switch. At boot it is ordered before
the display manager and systemd-user-sessions. The unit runs from the account
home, not from the source checkout. Inspect failures with
`journalctl -u fleet-dotfiles-druce.service`. A successful system build
does not mean home files have been applied.

The installer locks `~/.local/state/everything-nix/` and checks all
destinations before changing them. It refuses symlinked parent directories,
foreign links (including Stow), unexpected files and modified links.
Resolve conflicts yourself; do not delete the ownership record. After
resolving a conflict a system administrator can retry the failed service. Do not run
the installer as root or edit targets during a switch.

The switch is not a transaction across files. The ownership record
journals old and new link targets so an interrupted update can be retried.
A rollback to another generation with the account declared reconciles
links against that record. Writable files are seeded once, preserving
executable mode, and left alone even after deletion or rollback.

Unknown versions or malformed ownership records stop the update. A seed is
recorded only after creation succeeds. If interrupted between creation and
recording, preserve the unrecorded file elsewhere before retrying.

To change a link to a writable file, first retire the link in an intermediate
generation. To change a writable file to a link, move the local copy aside
first. An absent destination can become a link even if it was previously
seeded. The seed marker otherwise survives rollback to avoid reseeding.
File/directory changes also need an intermediate generation. Cleanup leaves
parent directories in place; remove empty ones yourself if necessary.

To retire all links, first deploy `fleet.dotfiles.users.druce = [ ];` and
verify cleanup before removing the account declaration. A generation
without the service cannot clean up links. Before the first Stow handoff,
establish an empty-manifest generation as a rollback point. Returning to
Stow also requires explicitly restoring the old links.
