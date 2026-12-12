# 13. Track agent-kit's main branch

Date: 2026-12-12

Status: Accepted

## Decision

The `agent-kit` input follows `github:drucedev/agent-kit/main` instead of a
release tag.

## Context

A tag ref never moves, so `nix flake update` re-locked the same tag and
`agentik` stayed at 0.1.3 after 0.1.5 was released. agent-kit has no release
branch.

## Consequences

Each lock bump picks up whatever is merged to `main`, including untagged
commits. The lock still pins an exact revision; roll back by reverting the lock
or by pointing the URL at a tag again.
