# 20. Run Pi Roam in a container on Ivaldi

Date: 2026-12-26

Status: Accepted

## Context

Pi Roam is a family assistant for Druce and his wife, not a tool for working on
Ivaldi. Its agents run commands and read the web, so a misled agent could do
whatever its account can. T3 Code runs as `druce`
([ADR 18](0018-run-t3-code-as-druce-on-ivaldi.md)), which is too much here.
Neither nixpkgs, llm-agents nor Pi's own flake packages Pi Roam.

## Decision

- Run one shared Pi Roam in a NixOS container with its own user namespace and
  network. Caddy serves it, and its own sign-in is the login.
- The container reaches the internet but no private or tailnet address, and
  cannot open connections to Ivaldi. The one exception is DNS on the router,
  which Ivaldi uses too; the router's other ports stay blocked.
- The service cannot use the host's Nix daemon, which would build outside those
  network limits.
- This repository sets which plugins run and turns off `AGENTS.md` files and
  prompt templates, in `pi-roam.json`. Skills stay on, so agents can have their
  own. Models, keys, search, people and instructions
  are set in Pi Roam's UI, so they are not in this public repository.
- The family assistant's plugins come from the private `drucedev/pid-mono`.
  Pi Roam follows its default branch with a read-only deploy key that the
  container makes itself, and installs an update when someone presses Update. A
  flake input would keep the key away from agents, but every plugin update
  would need a rebuild.
- Stop Pi Roam every night and copy its data to a folder only root can read,
  keeping seven copies.
- Package Pi's official release files in `packages/pi-roam`, pinned by the
  hashes in the release manifest. A community flake was rejected because it
  adds a third party whose code would update automatically.
- `pi` stays on llm-agents, which has the same version prebuilt.

## Consequences

- Profiles in Pi Roam separate chats, not files: all agents run as one user, and
  the owner can open everything.
- Keys entered in the UI are in the container, where agents run as the same user.
  Give them spending limits.
- Agents can read the deploy key, and with it all of `pid-mono`. They cannot
  write to that repository.
- Agents can look up the names of devices on the home network, but not connect to
  them.
- The container can read the host's Nix store, so secrets must never be in it.
- Pi Roam is alpha. The nightly update accepts a new version only if every
  plugin loads in it, but does not check that they work.
- The backups are on Ivaldi's only disk. They help after a bad update or a
  deletion, not after a disk failure.
