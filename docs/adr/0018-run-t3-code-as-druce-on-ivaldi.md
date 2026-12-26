# 18. Run T3 Code as Druce on Ivaldi

Date: 2026-12-26

Status: Accepted; supersedes [ADR 7](0007-run-t3-code-as-an-unprivileged-user-on-ivaldi.md).

## Context

ADR 7 gave T3 Code and its agents their own login account. T3 Code became
Druce's main way of working on Ivaldi, so projects, logins and settings lived
in an account that is nobody's, apart from Druce's own.

## Decision

- An account stands for a person, whether or not they use agents. Agents run
  as the person who starts them.
- T3 Code runs as `druce` in T3's own lingering user service, so `t3 update`
  and `t3 service` keep working. A system unit was rejected because it would
  replace both. The flake adds a drop-in and the memory protection
  `t3 service protect` would write, tied to Druce's pinned UID.
- T3 Code listens on loopback and is reached at `https://t3.home.druce.dev`
  through Caddy ([ADR 12](0012-serve-the-home-lab-behind-caddy-and-authelia.md)).
  It skips Authelia, whose login page T3's phone and desktop apps cannot pass;
  T3's pairing is the login.
- `NoNewPrivileges` stays on the service, so `sudo` does not work in T3's
  terminals and agents.
- Agents use Druce's own GitHub login.
- nix-ld supplies the libraries of T3's headless Chrome, which is not a Nix
  binary.

## Consequences

- Agents can read and change everything Druce can, including shell startup
  files, so a compromised agent could capture the `sudo` password typed in a
  later SSH session, and it reaches every repository Druce can. Thor already
  works this way.
- `NoNewPrivileges` prevents accidents, not attacks: a process can start another
  through Druce's user manager without it.
- Local processes reach the services behind Caddy directly on loopback and so
  bypass Authelia. Keep credentials out of services without their own login.
- `https://t3.home.druce.dev` is down while Caddy or its certificate is broken;
  SSH still works.
