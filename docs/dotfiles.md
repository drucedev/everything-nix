# Dotfiles

A system switch installs each account's configuration files from
[`dotfiles/`](../dotfiles/), without Home Manager or Stow
([ADR 15](adr/0015-manage-personal-files-with-system-generations.md)).

| Druce's selection | Thor | Ivaldi |
| --- | :---: | :---: |
| [CLI](../modules/users/druce/cli-files.nix): Starship, Fastfetch, btop, GitHub CLI | ✓ | ✓ |
| [Zsh](../modules/users/druce/zsh-files.nix) | ✓ | ✓ |
| [Neovim](../modules/users/druce/neovim-files.nix) | ✓ | ✓ |
| [Rebuild aliases](../modules/users/druce/rebuild.nix) | ✓ | |
| [Desktop apps](../modules/users/druce/desktop-app-files.nix): Zed, Cliamp | ✓ | |
| [Desktop session](../modules/users/druce/desktop-session-files.nix): Ghostty, swaylock, launchers, XDG | ✓ | |
| [Niri](../modules/users/druce/niri-files.nix), with [Thor's monitors](../modules/machines/thor/displays.nix) | ✓ | |
| [Hyprland](../modules/users/druce/hyprland-files.nix), with [Thor's monitors](../modules/machines/thor/displays.nix) | ✓ | |

## Change a file

Most files are read-only links into the Nix store. Edit the source in
`dotfiles/` and rebuild.

Files that applications rewrite are **writable copies**, created once:

- `~/.config/btop/btop.conf`
- `~/.config/cliamp/config.toml`
- `~/.config/gh/config.yml`
- `~/.config/mimeapps.list`, `user-dirs.dirs` and `user-dirs.locale`
- `~/.config/zed/settings.json`

A rebuild never overwrites a copy, and never recreates one you deleted. The
repository version is only the default for a new install. To keep a local
change, copy it back to `dotfiles/`; to reset a copy, copy it the other way.

## Add a file

Add an entry to a module in `modules/users/<name>/`, and select a new module
in the machine's `host.nix`:

```nix
fleet.dotfiles.users.druce = [
  {
    target = ".config/app/config.toml"; # relative to the home directory
    source = ../../../dotfiles/app/config.toml;
    writable = true; # only if the application rewrites it
  }
];
```

Then add the target to the expected list in `tests/dotfiles.nix`. Everything
here is public and world-readable in the Nix store: never add credentials,
such as `gh/hosts.yml`, or application state. Agent Kit and
[Bilskirnir](https://github.com/drucedev/bilskirnir) install their own files.

To turn a link into a writable copy, remove its entry, switch, then add it
back as writable. For the reverse, move the local copy aside first.

## When a switch reports a conflict

`fleet-dotfiles-<user>.service` runs as the user, at boot before login and on
any switch that changes the account's files. It checks every destination first and changes nothing if one
holds a file or link it did not create. See what it refused:

```sh
journalctl -u fleet-dotfiles-druce.service -b
```

Move that file aside, then retry with
`sudo systemctl restart fleet-dotfiles-druce.service`. It records what it
created in `~/.local/state/everything-nix/ownership.json`; do not edit or
delete that file.

If a switch is interrupted, run the same retry: links resume from the record.
The one exception is a writable copy created just before the interruption and
not yet recorded, which counts as a conflict; move it aside, then retry.

A rollback restores the older generation's links and leaves writable copies
alone. Old generations are garbage-collected, on Ivaldi after seven days;
rebuild an older one from its Git revision.

To stop managing an account, first switch with
`fleet.dotfiles.users.<name> = lib.mkForce [ ];` in the machine's `host.nix`.
A plain `[ ]` merges with the other selections and removes nothing. Check that
the links are gone before deleting the selections: a generation without the
service cannot clean up.

If Niri starts while `config.kdl` is missing, it writes a default one that
then counts as a conflict.

## Theme

Everything uses Catppuccin Mocha, with mauve (`#cba6f7`) as the accent.
Theme files from the official ports are verbatim; do not edit them by hand.
Changing the flavour touches, under `dotfiles/`:

- `btop/btop.conf` and `btop/themes/`
- `ghostty/config`
- `hypr/hyprland.lua` (window borders)
- `niri/cfg/layout.kdl` (focus ring)
- `nvim/init.lua`
- `swaylock/config`
- `zed/settings.json`

Quickshell's colours live in Bilskirnir's `Style.qml`, Pi's in Agent Kit, and
the greeter's in `modules/features/desktop/`.

## The old dotfiles repository

[drucedev/dotfiles](https://github.com/drucedev/dotfiles) is frozen at
`b6dcae6`. Only Völund, the work Mac, still uses it, until it moves here.
Make every change in this repository; Völund picks them up when it migrates.
`dotfiles/darwin/`, `rex/` and `zsh/darwin/` are kept for that and installed
nowhere yet.
