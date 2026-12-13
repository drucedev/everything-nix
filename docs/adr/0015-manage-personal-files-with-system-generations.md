# 15. Manage personal files with system generations

Date: 2026-12-13

Status: Accepted; supersedes the dotfiles clause of ADR 0003 at cutover.

## Context

We want a system switch to install each user's selected files, without Home
Manager or a second Stow step. Once migrated, this replaces the separate
dotfile repository decision in ADR 0003. Until cutover, Stow owns its links.

## Decision

Keep native files by application under `dotfiles/`, outside automatic module
discovery. Select by machine and account, not by OS alone: Ivaldi should not
get Zed or Cliamp, and its agent must not inherit Druce's home files.
Keep machine display data independent of personal styling.

Use one shared implementation with platform-specific activation running file
operations as the target user. Retain immutable sources through the system
generation and link individual files, not entire directories. Reject duplicate
destinations, unsafe parent paths and unmanaged conflicts, including Stow
links. Only replace or retire links known to match the previous managed
state. Seed explicit writable exceptions without overwriting local changes.
Rollback restores managed links, not mutable state.

## Consequences

Changing an immutable file requires a system rebuild, not just a Git pull.
Store each user's last applied ownership record outside the generation:
an older manifest cannot identify files added by a newer generation.

This means we own collision, cleanup and rollback behavior. Verify those in
isolated homes before transitioning existing links. Keep credentials and
runtime state out of the store; agent-kit and Bilskirnir remain independent.
