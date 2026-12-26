# 16. Load Zsh plugins from nixpkgs

Date: 2026-12-26

Status: Accepted

## Context

Zinit cloned itself and every plugin at their latest commit on first use, also
in Druce's `sudo`-capable account on Ivaldi. Nothing pinned or verified that
code.

## Decision

- Druce's Zsh selection installs the plugins from the host's nixpkgs, so
  `flake.lock` pins them. Zinit is gone.
- `load_plugin` finds them through `NIX_PROFILES` instead of store paths, so
  the dotfiles stay native files.
- The completion system starts before the plugins. Zinit used to record and
  replay the `compdef` calls that plugins make while loading.

## Consequences

Plugin updates arrive with a rebuild, and Ivaldi may run older versions than
Thor. A new plugin needs a package in `packages.nix`, its share directory in
`environment.pathsToLink`, and a `load_plugin` line. A missing plugin prints a
warning and the shell still starts.
