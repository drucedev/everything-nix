# 15. Manage personal files with system generations

Date: 2026-12-13

Status: Accepted; replaces the separate Stow repository named in ADR 0003.

## Context

Dotfiles lived in a separate repository and needed a second, manual Stow
step on each machine. We want a system switch to install each user's selected
files, without Home Manager.

## Decision

Keep native files by application under `dotfiles/`, outside automatic module
discovery. Select by machine and account, not by OS alone: Ivaldi should not
get Zed or Cliamp, and its agent must not inherit Druce's home files.
Keep machine display data independent of personal styling.

Use one shared implementation with platform-specific activation running file
operations as the target user. Retain immutable sources through the system
generation and link individual files, not entire directories. Reject duplicate
destinations, unsafe parent paths and unmanaged files or links. Only replace or retire links known to match the previous managed
state. Seed explicit writable exceptions without overwriting local changes.
Rollback restores managed links, not mutable state.

## Consequences

Changing an immutable file requires a system rebuild, not just a Git pull.
Store each user's last applied ownership record outside the generation:
an older manifest cannot identify files added by a newer generation.

We own collision, cleanup and rollback behavior, and test it in disposable
homes (`tests/dotfiles.py`). Keep credentials and runtime state out of the
store; agent-kit and Bilskirnir remain independent.
