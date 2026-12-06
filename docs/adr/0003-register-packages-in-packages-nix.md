# 3. Register user-facing packages in packages.nix

Date: 2026-11-22

Status: Accepted

## Decision

`modules/packages.nix` is the single registry for user-facing packages. Host
modules add only the runtime packages their own programs need. Dotfiles live
in a separate GNU stow repository.
