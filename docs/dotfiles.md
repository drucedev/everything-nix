# System-managed home files

Phase 4 introduces the installer but selects no accounts. Existing Stow
links remain in place. Do not remove them to run the tests below.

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
example, after importing native files into the repository, a module under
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
