# 3. Register user-facing packages in packages.nix

Date: 2026-11-22

Status: Accepted. Amended in phase 3 to separate shared definitions from
host and user selections (ADR 0014).
ADR 0015 replaces the dotfiles clause at cutover.

## Decision

`modules/packages.nix` defines package groups and overrides once, as
functions of the host's package set. Machines and features select system
packages; shared user modules select personal packages. Dotfiles still
live in a separate GNU Stow repository until the ADR 0015 cutover.

## Consequences

The same shell and development tools belong to Druce's profile on Thor and to the
system on Ivaldi. The latter's lingering T3 service searches the system
path, not Druce's profile (ADR 0007). Profile selection controls discovery
in a session, not access to world-readable programs in the Nix store.
