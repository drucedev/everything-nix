# System-managed home files

Thor selects [CLI](../modules/users/druce/cli-files.nix),
[Zsh](../modules/users/druce/zsh-files.nix),
[Neovim](../modules/users/druce/neovim-files.nix),
[desktop app](../modules/users/druce/desktop-app-files.nix),
[desktop session](../modules/users/druce/desktop-session-files.nix) and
[Niri](../modules/users/druce/niri-files.nix) files for Druce. Thor supplies
its [monitor layout](../modules/machines/thor/displays.nix) itself.
Ivaldi still has an empty manifest. No files are selected for the agent.
File selections are independent of who owns the corresponding packages.

## Phase 5f: Thor Niri

Start from the verified desktop checkpoint (`6b965e2`). **Stay logged in
and do not lock the screen or restart Niri** until verification passes: a
new session needs a complete config. Keep a terminal open.

All nine files become read-only links. Thor owns `cfg/display.kdl`, and an
assertion rejects a machine that selects the Niri files without one. The
named workspaces in `cfg/layout.kdl` still refer to Thor's outputs.

```sh
sudo nixos-rebuild build --flake .#Thor &&
  bash scripts/handoff-niri.sh &&
  sudo nixos-rebuild switch --flake .#Thor &&
  bash scripts/handoff-niri.sh --verify
```

The running session keeps its settings while `config.kdl` is absent, so
the script moves that file first and the installer restores it last. Verify
expects 42 links and 8 seeds and runs `niri validate`. Then log out and back
in to check the monitors, workspaces, bar and wallpaper.

### Recovery

A session started without `config.kdl` makes Niri write a default one, which
the installer then refuses to replace. If that or anything else goes wrong,
work from a terminal or a text console (Ctrl+Alt+F3) and do not log in
graphically until the last step passes.

1. If `switch` never ran, go to step 3. Otherwise look at the service with
   `journalctl -u fleet-dotfiles-druce.service -b`.
2. Run `sudo nixos-rebuild switch --rollback` if the previous generation is
   `6b965e2`, or rebuild from a clean checkout of it. An error about Niri's
   config during this step is harmless: a running session keeps its settings.
3. From the phase 5f checkout, run `bash scripts/handoff-niri.sh --restore`.
   It stops if Nix still manages any Niri file, keeps an unexpected
   `config.kdl` under another name, puts the Stow links back and validates
   the result.

## Phase 5e: Thor desktop files

Use checkout `6b965e2` for this step, not a later revision.

Start from the verified editor checkpoint (`3945c54`). Keep a working
terminal open. Avoid logging out, locking the session or changing default
apps and directories until verification finishes. No Niri reload is needed.

| Files | Policy |
| --- | --- |
| Ghostty, swaylock, Android environment, executable `awww-start` | Read-only links |
| Cliamp, X and Zenmoney launchers and their three icons | Read-only links |
| `mimeapps.list`, `user-dirs.dirs`, `user-dirs.locale` | Seed once; future XDG changes stay local |

From the repository root as Druce, without pulling between steps:

```sh
sudo nixos-rebuild build --flake .#Thor &&
  bash scripts/handoff-desktop.sh &&
  sudo nixos-rebuild switch --flake .#Thor &&
  bash scripts/handoff-desktop.sh --verify
```

The script verifies the previous 23 links, checks all 13 incoming Stow
links against the checkout and moves only those links to adjacent
`.stow-5e` backups. If any check fails, stop and inspect before continuing.
Verification expects 33 links and eight recorded seeds. It checks the
wallpaper helper's executable bit and the three new copies against their
initial contents, not the contents of the five earlier writable files.
After verification, run `ghostty +validate-config`: a second window reuses
the settings the running process already loaded. Then check launcher icons
and default browser selection. The nine Niri files remain under Stow.

For a partial handoff before switching, restore moved backups only where
the original names are absent. After a switch, inspect the service and
journal first. If rollback is necessary and the previous generation is the
verified `3945c54` system, use `sudo nixos-rebuild switch --rollback`.
Otherwise rebuild from a clean checkout of `3945c54`. Confirm the ten new
managed links are gone before restoring those backups with
`mv -nT "$link.stow-5e" "$link"`. Never replace an intervening file or
dangling link. Keep writable copies and their backups; rollback does not
remove or restore them. To reapply after a completed handoff, move only
restored Stow links aside again and switch without rerunning the handoff.

## Phase 5d: Thor editors and writable settings

Use checkout `3945c54` for this step, not a later revision.

Start from the verified Zsh checkpoint (`7f19731`). Close Neovim, Zed,
btop and Cliamp and pause any GitHub CLI configuration edits. Keep these
apps closed through verification: they can rewrite settings on exit.

| Files under `~/.config` | Policy |
| --- | --- |
| Neovim's seven Lua files and `zed/debug.json` | Read-only links, updated on switch |
| `nvim/lazy-lock.json`, `zed/settings.json` | Seed once; local editor updates persist |
| `btop/btop.conf`, `cliamp/config.toml`, `gh/config.yml` | Seed once; local preferences persist |

Never import `gh/hosts.yml`, tokens, browser cookies, conversations or
plugin data. A writable copy is not synchronized. To change the defaults
for future installs, review the local diff and update the repository
source deliberately. Rebuilds neither overwrite a seeded copy nor restore
one you delete. To reset it, preserve any edits and copy the corresponding
file from `dotfiles/` manually as Druce.

Run from the repository root as Druce, without pulling between steps:

```sh
sudo nixos-rebuild build --flake .#Thor &&
  bash scripts/handoff-editors.sh &&
  sudo nixos-rebuild switch --flake .#Thor &&
  bash scripts/handoff-editors.sh --verify
```

The handoff checks all 15 prior links and compares the 13 incoming Stow
files to this checkout before moving them to adjacent `.stow-5d` backups.
If any contents differ, stop and preserve local edits before proceeding.
Verification expects 23 managed links and five writable copies matching
their initial contents. After reopening applications, local changes to
the copies are expected; do not use this one-time comparison to reset them.

### Recovery

If the handoff stops before switching, restore moved backups only where the
original name is absent. If the switch started, check the service first:

```sh
systemctl status fleet-dotfiles-druce.service
journalctl -u fleet-dotfiles-druce.service -b
```

If rollback is needed and the previous generation is the verified
`7f19731` system, run `sudo nixos-rebuild switch --rollback`. Otherwise,
from a clean checkout of `7f19731`, run `sudo nixos-rebuild switch --flake .#Thor`.
Verify the service is active and the eight new managed links are absent
before optionally restoring those eight backups with
`mv -nT "$link.stow-5d" "$link"`. Never replace a file or dangling link.

**Writable copies survive rollback.** Leave them and their backups intact.
Never re-stow over them or delete the ownership record. If interrupted
during seeding, compare the actual copies with the recorded seeds before
retrying.

After a completed handoff and rollback, do not rerun the handoff script.
If you restored the eight Stow links, verify and move only those links
aside again. Switch from the phase 5d checkout to recreate the eight links.
Recorded writable copies stay local even when missing.

## Phase 5c: Thor Zsh

Use checkout `7f19731` for this step, not a later revision.

Start from the verified CLI checkpoint (`5a3c944`). Keep a working terminal
open until a second shell passes the checks. Do not pull updates, use
`uu` or run Stow during the handoff. From the repository root as Druce:

```sh
bash tests/zsh.sh &&
  sudo nixos-rebuild build --flake .#Thor &&
  bash scripts/handoff-zsh.sh &&
  sudo nixos-rebuild switch --flake .#Thor
```

The smoke test uses a temporary home, not the live Zsh files. The handoff
compares 11 live links against the original `08cdcd2` blobs, checks the
prior CLI links and moves only those 11 Zsh links to adjacent `.stow-5c`
names. The new `rebuild.zsh` replaces Thor's global Zsh alias block.
History, Zinit plugins, completion caches and any old `.zcompdump` are
not managed. Do not delete the backups yet.

Check the service, then open a fresh terminal to confirm the prompt and
aliases. Test the bootstrap without inheriting the old shell's ZDOTDIR:

```sh
bash scripts/handoff-zsh.sh --verify &&
  env -u ZDOTDIR zsh -lic 'print -r -- "$ZDOTDIR" "$HISTFILE"; alias uu v'
```

The verifier checks all 15 links against the ownership record and compares
the eight unchanged Zsh files with their backups. The bootstrap, alias
comments and interactive startup file changed; rebuild aliases are new.
Expect `~/.config/zsh`, `~/.local/state/zsh/history`, and the usual rebuild
and Neovim aliases. If the handoff stops before switching, inspect the
backups and restore only moved links whose original names are absent.

If the switch reported a failure, inspect `systemctl status
fleet-dotfiles-druce.service` and `journalctl -u fleet-dotfiles-druce.service`
first. Another unit may have failed even if the files were installed.
If the handoff failed or new shells are broken and the previous generation
is the verified `5a3c944` system, use `sudo nixos-rebuild switch --rollback`.
Otherwise rebuild from a clean checkout of `5a3c944`. Verify the service retired
the Zsh links, including `rebuild.zsh`, leaving just the three CLI links.
For each moved link, restore with `mv -nT "$link.stow-5c" "$link"` only
when neither a file nor a dangling link occupies the destination.

## Phase 5b: Thor CLI files

Use the phase 5b checkout (`5a3c944`) for this step, not a later revision.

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

Völund still uses that checkout, so it keeps changing. Last synced:
`9cc34ed`, which added Docker settings to the shared `.zshenv` and to
`darwin.zsh`. No Linux file changed between the two revisions.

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
