# 3. Register user-facing packages in packages.nix

Date: 2026-11-22

Status: Accepted. ADR 0014 clarifies definitions versus selections.
ADR 0015 replaces the dotfiles clause at cutover.

## Decision

`modules/packages.nix` is the single registry for user-facing packages. Host
modules add only the runtime packages their own programs need. Dotfiles live
in a separate GNU stow repository.
