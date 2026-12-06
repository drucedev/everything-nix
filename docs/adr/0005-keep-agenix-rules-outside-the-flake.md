# 5. Keep agenix rules outside the flake

Date: 2026-11-22

Status: Accepted

## Decision

- `secrets.nix` lists which host keys can decrypt each secret. Only the
  `agenix` CLI reads it; the flake never imports it.
- Hosts read their identity from `/var/lib/agenix/age-key`. Key generation
  steps live in `docs/<host>.md`.
