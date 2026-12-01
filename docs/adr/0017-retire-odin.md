# 17. Retire Odin

Date: 2026-11-30

Status: Accepted

## Context

Nix 2.36 ships no installer or binaries for x86_64-darwin, and
`cachix/install-nix-action` v32 dropped the platform, so the `macos-26-intel`
CI leg can no longer install Nix. nixpkgs 26.05 is already the last release
for x86_64-darwin.

## Decision

- Remove Odin, the `darwin` input, all `darwin.*` options, and the
  x86_64-darwin system from `main`.
- `nixpkgs` moves from `nixpkgs-26.05-darwin` to `nixos-26.05` and replaces
  `nixpkgs-stable`; it serves Ivaldi and the per-system tools.
- Keep the last Odin configuration on the `odin` branch, which is not
  maintained or checked by CI.
- CI runs only on `ubuntu-latest`.

## Consequences

- This supersedes ADR 0002's darwin pin, ADR 0005's macOS CI leg, and ADR
  0008's nix-darwin shell. Odin details in ADRs 0001, 0004, and 0006 are
  historical.
- The flake has two nixpkgs inputs: `nixpkgs` (stable) and
  `nixpkgs-unstable`.
