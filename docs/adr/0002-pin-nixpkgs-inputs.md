# 2. Pin nixpkgs inputs per host and keep llm-agents independent

Date: 2026-11-22

Status: Accepted

## Decision

- `nixpkgs` (`nixos-26.05`) serves Ivaldi and the per-system tools.
- `nixpkgs-unstable` serves Thor and the dev shell.
- `llm-agents` provides the coding tools (Pi, Claude Code, T3 Code). It is
  tested only against its own pinned nixpkgs-unstable, and Numtide's cache
  serves prebuilt binaries for that pin, so the input has no `follows` and
  the hosts trust `https://cache.numtide.com`.

## Consequences

The lock carries a third nixpkgs, `llm-agents`' own pin.
