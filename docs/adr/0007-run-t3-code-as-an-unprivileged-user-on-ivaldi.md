# 7. Run T3 Code and agents as an unprivileged user on Ivaldi

Date: 2026-11-22

Status: Superseded by [ADR 18](0018-run-t3-code-as-druce-on-ivaldi.md)

## Context

`t3 service install` creates and owns a systemd user unit, and Ivaldi is
headless. T3 Code runs every provider CLI as its own child process; as
`druce`, they could read druce's SSH key and tokens, and only the `sudo`
password would stand between them and root.

## Decision

- The `agent` user (UID pinned to 1001) owns T3 Code's lingering user service,
  `~/.t3`, the provider logins, and the project checkouts. It is not in
  `wheel` and cannot write outside its home, `/tmp`, and the Nix daemon,
  which it uses as an untrusted user so projects can use devShells and
  direnv.
- Agent accepts SSH logins with Thor's key, which gives the full login
  session `systemctl --user` needs. Without sudo, the login grants nothing
  that key does not already reach through `druce`.
- Druce and agent share no group and agent's home stays private. Agent work
  happens in agent's own session, so druce never touches files agents
  control.
- The `t3code.service` drop-in sets `NoNewPrivileges` and pins
  `T3CODE_PORT=3773`;
  `~/.t3/service.env` can still override the port.
- The flake declares the memory protection `t3 service protect` would write
  through `sudo`; the per-user unit names derive from the agent's pinned UID.
  `DefaultOOMScoreAdjust=200` applies to every user manager.
- Ivaldi uses the upstream CLI/server output so Numtide supplies a prebuilt
  package. Provider CLIs are installed system-wide because `t3` puts them
  only on its own PATH.
- T3's headless Chrome is not a Nix binary and `t3 browser setup` uses apt;
  nix-ld supplies its libraries.
- TCP 3773 and SSH are open only on the wired LAN interface `enp1s0` and the
  tailnet ([ADR 11](0011-reach-hosts-over-tailscale.md)); T3 Connect is
  outbound. Do not forward the port: a pairing code is the only
  authentication.
- A dedicated user was chosen over a NixOS container or microVM: it keeps
  T3's own service management and needs no port forwarding or separate store.

## Consequences

- Agents share the host network and can read world-readable files.
- Druce's dotfiles and `sudo` path stay out of agents' reach, so a rebuild
  as druce cannot be hijacked from an agent session.
- Agent's shell configuration is agent-controlled; do not run `sudo` or type
  secrets meant for druce in an agent session.
- Agents push with their own `gh` login, a fine-grained token limited to the
  repositories they need.
