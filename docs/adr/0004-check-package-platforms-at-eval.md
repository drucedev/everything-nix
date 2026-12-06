# 4. Check package platforms during evaluation-only CI

Date: 2026-11-22

Status: Accepted

## Context

CI runs `nix flake check --no-build` on `ubuntu-latest`, so nothing is built
and a package that cannot run on a host's OS would only fail at install time.

## Decision

- A `<host>-supported-packages` check fails evaluation when a host's system or
  user packages declare `meta.platforms` without the host's OS. New hosts are
  picked up automatically.
- Platforms are compared by OS family, not full system triple, because
  nixpkgs architecture annotations are often stricter than reality.
