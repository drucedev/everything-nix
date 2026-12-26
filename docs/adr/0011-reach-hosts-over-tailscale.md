# 11. Reach Thor and Ivaldi over Tailscale

Date: 2026-12-06

Status: Accepted

## Context

Thor and Ivaldi are reachable only from the home LAN. The phone needs SSH and
T3 Code on both from anywhere, without forwarding ports on the router.

## Decision

- Both hosts run `tailscaled` from `nixos.base`. `openFirewall` opens its UDP
  port for direct connections; everything else stays closed on the WAN side.
- The tailnet interface opens TCP 3773 on Thor, and TCP 22 and 443 on Ivaldi,
  which serves T3 Code through Caddy
  ([ADR 18](0018-run-t3-code-as-druce-on-ivaldi.md)). Thor runs no SSH server.
- Each host joins the tailnet once by hand with `sudo tailscale up`; the node
  key lives in `/var/lib/tailscale`, outside the flake. Key expiry is disabled
  for both hosts in the admin console, so they stay reachable while away.
- OpenSSH stays the SSH server; Tailscale SSH is not enabled.
- Ivaldi advertises its LAN address `192.168.1.5/32` as a subnet route for
  the home lab ([ADR 12](0012-serve-the-home-lab-behind-caddy-and-authelia.md)).
  A tailnet policy must grant that address as a destination.

## Consequences

- T3's pairing code is the only authentication in front of T3 Code, so every
  tailnet device can try to pair. Keep the tailnet to your own devices, or
  restrict both routes with a tailnet ACL before sharing nodes or inviting users.
- A reinstall needs another `tailscale up` and removal of the old node.
