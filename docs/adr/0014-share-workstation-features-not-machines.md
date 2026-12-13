# 14. Share workstation features, not machines

Thor and the planned Intel Mac installation of Odin need similar system
infrastructure but may offer different sessions to different people. Neither
host inherits the other. Keep the dendritic composition in ADR 0001 and use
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
  stay with the host. Keep package definitions reusable per host's pkgs.

Extract shared behavior when consumers need it. Keep explicit deferred
modules rather than building a second registry of string-based imports.
