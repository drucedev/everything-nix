# 19. Leave home-lab logins to each service

Date: 2026-12-26

Status: Accepted; supersedes the Authelia login in
[ADR 12](0012-serve-the-home-lab-behind-caddy-and-authelia.md)

## Context

Authelia guarded two sites: Homepage, which only shows links, and the UniFi
gateway, which has its own login and answers on the LAN without Caddy. Home
Assistant and T3 Code cannot use it. Port 443 is open to Druce's trusted
network and tailnet; the guest and IoT networks were tested and cannot reach
it. The router forwards nothing to Ivaldi and has UPnP off.

## Decision

- Remove Authelia without a replacement.
- A service that holds credentials or can control something needs its own
  login, or Caddy's `basic_auth` when it has none. Harmless pages need no
  login.

## Consequences

- Homepage is open to the trusted network and tailnet. It gets a login before
  any widget that needs a key.
- UniFi's own login is the only one protecting the gateway from those networks.
- The rule relies on the network boundary. Revisit it before letting guests or
  IoT devices reach Ivaldi, sharing the tailnet, or forwarding a port.
- There is no single sign-on.
