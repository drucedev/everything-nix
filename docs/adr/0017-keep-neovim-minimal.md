# 17. Keep Neovim minimal

Date: 2026-12-26

Status: Accepted

## Context

LazyVim brought about 30 plugins, and its plugin manager and Mason downloaded
code on first use, also in Druce's `sudo`-capable account on Ivaldi. Druce
writes code in Zed and uses Neovim for quick edits.

## Decision

- One `init.lua` with two plugins, mini.nvim and Catppuccin. No plugin manager,
  Mason or language servers.
- The host's nixpkgs supplies both plugins, as for Zsh
  ([ADR 16](0016-load-zsh-plugins-from-nixpkgs.md)). They join Druce's profile
  as a native Neovim package under `share/nvim/site`, which Neovim searches
  through `XDG_DATA_DIRS`, so the `neovim` package stays unwrapped and other
  accounts get no plugins.

## Consequences

`init.lua` must work with both hosts' Neovim and mini.nvim versions. A new
plugin needs an entry in `packages.nix`.
