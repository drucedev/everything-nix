# 7. Run T3 Code and agents as an unprivileged user on Ivaldi

Date: 2026-11-22

Status: Accepted

## Context

`t3 service install` creates and owns a systemd user unit, and Ivaldi is
headless. T3 Code runs every provider CLI as its own child process; as
`druce`, they could read druce's SSH key and tokens, and only the `sudo`
password would stand between them and root.

## Decision

- The `agent` user (UID pinned to 1001) owns T3 Code's lingering user service,
  `~/.t3`, the provider logins, and the project checkouts. It is not in
  `wheel`, has no SSH login, and cannot write outside its home, `/tmp`, and
  the Nix daemon, which it uses as an untrusted user so projects can use
  devShells and direnv.
- Druce joins the `agent` group. Agent's home is mode 770 and the
  `t3code.service` drop-in sets `UMask=0007`, so files T3 creates are
  writable by druce; credential files CLIs create as mode 600 stay private.
- The drop-in sets `NoNewPrivileges` and pins `T3CODE_PORT=3773`;
  `~/.t3/service.env` can still override the port.
- The flake declares the memory protection `t3 service protect` would write
  through `sudo`; the per-user units name UID 1001.
  `DefaultOOMScoreAdjust=200` applies to every user manager.
- Ivaldi uses the upstream CLI/server output so Numtide supplies a prebuilt
  package. Provider CLIs are installed system-wide because `t3` puts them
  only on its own PATH.
- T3's headless Chrome is not a Nix binary and `t3 browser setup` uses apt;
  nix-ld supplies its libraries.
- TCP 3773 and SSH are open only on the wired LAN interface `enp1s0`. 3773 is
  for LAN pairing only; T3 Connect is outbound. Do not forward the port: a
  pairing code is the only LAN authentication.
- A dedicated user was chosen over a NixOS container or microVM: it keeps
  T3's own service management and needs no port forwarding or separate store.

## Consequences

- Agents share the host network and can read world-readable files.
- Git, direnv, and build tools read configuration from the repository, so
  running them as druce in an agent checkout runs code agents control. Inspect
  those checkouts as `agent` or review changes first, and do not add them to
  druce's `safe.directory`.
- Agents push with their own `gh` login, a fine-grained token limited to the
  repositories they need.
