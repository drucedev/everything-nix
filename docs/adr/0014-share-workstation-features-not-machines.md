# 14. Share workstation features, not machines

Date: 2026-12-13

Status: Accepted

## Context

Thor and the planned Intel Mac installation of Odin need similar system
infrastructure but may offer different sessions to different people. Neither
host inherits the other. Even a disabled ReGreet
definition from Thor fails option validation on Ivaldi's stable input.

## Decision

Keep the dendritic composition in ADR 0001 and use
these ownership rules as we migrate:

- `modules/machines/<host>/host.nix` is the starting point for a machine's
  identity and selections. Keep its disks, hardware, displays and exceptions
  alongside it. Keep applications unique to Ivaldi there too.
- `modules/platforms/<os>/` holds OS defaults. A profile groups defaults for
  a role. A workstation supplies desktop infrastructure, not a mandatory
  compositor, GPU driver or set of personal applications.
- `modules/features/` supplies selectable capabilities such as Niri. A
  machine offers sessions; a user chooses among them.
- `modules/users/<name>/` defines a shared account and personal selections.
  A user on a server need not receive their desktop tools. Host-only accounts
  stay with the host. Keep definitions and overrides in
  `modules/packages.nix` using each host's pkgs. Only selections move to
  hosts and users as their package ownership changes.

## Consequences

Machine files merge selected deferred modules, so only consumers evaluate
their options. Choose features valid for the host's input: `niriGreeter`
currently needs unstable. Keep the NVIDIA driver policy selectable separately
from workstation graphics so it is explicit on Thor and absent on Odin.
Kernel module loading stays with Thor's hardware.

Use existing NixOS switches directly for single settings
such as Steam. T3 access is explicit: selecting Tailscale alone does not
grant TCP access to T3.

Extract shared behavior when consumers need it. Keep explicit deferred
modules rather than building a second registry of string-based imports.
