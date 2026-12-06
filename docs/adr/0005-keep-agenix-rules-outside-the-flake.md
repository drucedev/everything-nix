# 5. Keep agenix rules outside the flake

Date: 2026-11-22

Status: Accepted

## Decision

- `secrets/secrets.nix` lists which keys can decrypt each secret. Only the
  `agenix` CLI reads it, run from `secrets/`; the flake never imports it.
- Encrypted `*.age` files live next to it in `secrets/`.
- Hosts read their identity from `/var/lib/agenix/age-key`. Key generation
  steps live in `docs/<host>.md`.
