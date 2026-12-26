# 12. Serve the home lab behind Caddy and Authelia on Ivaldi

Date: 2026-12-06

Status: Accepted, except the Authelia login, which
[ADR 19](0019-leave-home-lab-logins-to-each-service.md) removes

## Context

Future web services on Ivaldi need one entry point, one login, and HTTPS,
reachable from the home LAN without Tailscale and from anywhere over the
tailnet, but not from the internet.

## Decision

- Services live under `home.druce.dev`. The `home` subzone is delegated from
  Namecheap to deSEC, whose API lets lego issue one wildcard certificate for
  `home.druce.dev` and `*.home.druce.dev` through the DNS-01 challenge. The
  rest of `druce.dev` stays at Namecheap.
- Public DNS points `home.druce.dev` and `*.home.druce.dev` at Ivaldi's
  reserved LAN address `192.168.1.5`. Ivaldi advertises that `/32` as a
  Tailscale subnet route, so the same name and address work on the LAN and
  over the tailnet. Nothing is forwarded on the router.
- deSEC's secondary nameservers can lag for minutes, so lego waits up to 10
  minutes for the challenge record instead of its 2-minute default.
- Caddy terminates TLS on 443 (LAN and tailnet only) with the lego
  certificate and proxies each service by host name.
- Authelia is the default login: hosts require two factors through Caddy's `forward_auth`, and apps with OIDC can use it later. Users
  live in the agenix secret `authelia-users.age`; password reset is off.
- Authelia's JWT secret and storage encryption key are generated on Ivaldi on
  first start and never leave it.
- Homepage at `home.druce.dev` is the landing page. Service modules add
  their own tiles.
- Home Assistant at `ha.home.druce.dev` skips Authelia and uses its own login,
  because the companion app cannot pass `forward_auth`. Enable its MFA per
  user.
- T3 Code at `t3.home.druce.dev` skips Authelia for the same reason and relies
  on its pairing ([ADR 18](0018-run-t3-code-as-druce-on-ivaldi.md)).
- `unifi.home.druce.dev` proxies the UniFi gateway at `192.168.1.1` behind
  Authelia. Caddy skips verifying the gateway's self-signed certificate; the
  hop stays on the LAN. Caddy passes the client's `Host` and speaks HTTP/1.1
  to the gateway, because since Caddy 2.11 an HTTPS upstream otherwise gets
  its own address as `Host` and UniFi OS rejects the WebSocket upgrades.

## Consequences

- Each service has its own module under `modules/machines/ivaldi/services/`:
  `caddy.nix`
  holds the certificate and proxy, `authelia.nix` the login and the Caddy
  snippet `authelia`, `homepage.nix` the dashboard. A new service is a new
  module with a local listener and a virtual host that uses
  `useACMEHost = "home.druce.dev"` and `import authelia`.
- The login portal stays on its own origin, `auth.home.druce.dev`, apart from
  the apps.
- Authelia's notifier writes to a file, so identity-verification codes for
  registering a second factor are read from
  `/var/lib/authelia-main/notifications.txt`.
- A reinstall loses the storage key and database: second factors must be
  registered again.
- The flake does not evaluate until `desec.age` and `authelia-users.age`
  exist.
