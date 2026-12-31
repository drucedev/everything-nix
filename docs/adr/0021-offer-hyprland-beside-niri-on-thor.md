# 21. Offer Hyprland beside Niri on Thor

Date: 2026-12-30

Status: Accepted

## Context

Counter-Strike 2 runs uncapped on Thor's NVIDIA card. Without tearing the
compositor holds each frame until the next refresh. Niri 26.12 has no tearing
and no explicit sync, and Smithay has neither tearing nor async page flips to
build on. Hyprland has both, a scrolling layout, and a tearing fix for NVIDIA
in 0.57.2, the version in nixos-unstable.

## Decision

- Thor offers Hyprland as a second session (ADR 14). Niri stays the default
  session and the greeter's host, so a broken Hyprland release never blocks a
  login.
- Hyprland comes from nixpkgs through `programs.hyprland`, not from its flake:
  no extra input, cache or Mesa pairing to maintain.
- The configuration is Lua, the only format Hyprland 0.57 reads.
  `hyprland.lua` is Druce's, and the machine supplies `display.lua` with its
  monitors and the workspaces bound to them.
- It follows Hyprland's defaults, including the dwindle layout, and departs
  from them only for hardware, colours, window effects and habits. It is not
  a copy of the Niri configuration.
- Alt is the modifier in both sessions. Lock, power menu and wallpaper stay on
  Super+Alt.
- Niri's named workspaces become numbered ones, 1 to 3 on DP-5 and 4 to 5 on
  HDMI-A-5, because Hyprland numbers workspaces across all monitors.
- Tearing is on globally and granted to Counter-Strike 2 alone by an
  `immediate` window rule. A second rule denies it to every other class,
  because a window without a rule may request tearing itself. VRR stays off:
  the game runs above the refresh rate, where the two do not combine.
- No NVIDIA environment variables are set. Hyprland's NVIDIA page no longer
  lists any and defers to the distribution's driver setup, which the `nvidia`
  feature already provides.

## Consequences

regreet ignores the NixOS default session: it preselects the account's last
session, or an arbitrary one for an account that has never logged in.

Shared keys and window rules must be kept in step by hand; the layouts and
their keys differ. Alt bindings take precedence over applications' own, such as
Alt+Left in a browser. Screenshots need grim and slurp, which the
session's package set adds.

Tearing applies only while the game is fullscreen and the only surface on its
monitor; `hyprctl monitors` reports the reason in `tearingBlockedBy`
otherwise. Hyprland calls tearing experimental. Bilskirnir is started the same
way as under Niri but is untested on Hyprland.

`tests/hyprland.sh` validates the Lua files with `Hyprland --verify-config`.
CI does not run it, and it does not execute key bindings.
