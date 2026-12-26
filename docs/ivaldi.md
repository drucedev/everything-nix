# Install Ivaldi

Start with [host.nix](../modules/machines/ivaldi/host.nix) for machine defaults.
Ivaldi selects the [development](../modules/features/development.nix) and
[T3 firewall](../modules/features/t3code-access.nix) features, not the
workstation profile.
The [machine directory](../modules/machines/ivaldi/) also holds
access, agent runtime, resource limits and home-lab services.
See [shared NixOS settings](../modules/platforms/nixos/) and
[package definitions](../modules/packages.nix).

Headless NixOS home server, x86_64-linux: UEFI, GPT with an ESP, systemd-boot.
Ivaldi installs the shell tools system-wide so Druce, root and the agent
can all use bat, lsd, fzf, zoxide, fastfetch, Starship, btop and
Neovim. No Cliamp, Proton Pass CLI or Zed is selected.
Development tools, `tmux`, `age`, Pi, Claude Code, Open Code Review (`ocr`),
Agent Kit's `agentik`, and the T3 Code server (`t3`) with its provider CLIs
stay system-wide for the agent service and SSH sessions.

## Before the installer

1. On Thor, check what the install would build locally. Expect only small
   configuration derivations under "will be built"; Thor trusts the Numtide
   cache, so anything large there would also compile on Ivaldi's N100.

   ```sh
   nix build .#nixosConfigurations.Ivaldi.config.system.build.toplevel --dry-run
   ```

2. Reserve Ivaldi's wired MAC address in the UniFi Gateway (Client Devices →
   Settings → Fixed IP Address). The live USB and the installed system share
   the address. Add a UniFi Local DNS Record (Settings → Policy Table → DNS)
   mapping `ivaldi.lan` to it. The firewall opens SSH and T3 only on the wired
   interface, `enp1s0`, and the tailnet interface, `tailscale0`.

3. SSH is key-only, with Thor's key already in
   `modules/machines/ivaldi/access.nix`. Add
   any other public key to `users.users.druce.openssh.authorizedKeys.keys`
   there. The console password still works, including for `sudo`.

## Install from Thor

Boot the NixOS minimal installer in UEFI mode, on wired DHCP or Wi-Fi via
`nmtui`. On Ivaldi's console, set a temporary password for the live `nixos`
user:

```sh
passwd
```

Everything else runs on Thor. Authorize Thor's key and identify the disk:

```sh
ssh-copy-id -o HostKeyAlias=ivaldi-installer nixos@<ivaldi-ip>
ssh -o HostKeyAlias=ivaldi-installer nixos@<ivaldi-ip> \
  'lsblk -o NAME,PATH,SIZE,TYPE,MODEL,SERIAL,FSTYPE; ls -l /dev/disk/by-id'
```

If the disk changed, set `device` in `modules/machines/ivaldi/disk.nix` to the
whole-disk `/dev/disk/by-id` entry, never a `-partN` one, then confirm:

```sh
nix eval --raw .#nixosConfigurations.Ivaldi.config.disko.devices.disk.main.device
```

The install erases Ivaldi's age identity, and without one the first boot cannot
decrypt its secrets. Create a new identity on Thor:

```sh
extra=$(mktemp -d)
install -d -m 0755 "$extra/var" "$extra/var/lib"
install -d -m 0700 "$extra/var/lib/agenix"
nix shell nixpkgs#age -c \
  age-keygen -pq=false -o "$extra/var/lib/agenix/age-key"
```

`-pq=false` matters: age cannot encrypt one secret to both a post-quantum key
and Thor's SSH key. Replace the `ivaldi` key in `secrets/secrets.nix` with the
public key it prints, then re-encrypt every secret to it:

```sh
(cd secrets && nix run github:ryantm/agenix -- -r -i ~/.ssh/id_thor)
```

In the same shell, install with
[nixos-anywhere](https://github.com/nix-community/nixos-anywhere). It builds on
Thor and copies the closure, so nothing compiles on Ivaldi. Skip the reboot
phase to set `druce`'s password first:

```sh
# WARNING: erases the disk configured in modules/machines/ivaldi/disk.nix
# (512M ESP, 4G swap, ext4 root).
nix run github:nix-community/nixos-anywhere -- \
  --flake .#Ivaldi --build-on local --phases disko,install \
  --ssh-option HostKeyAlias=ivaldi-installer \
  --extra-files "$extra" \
  --generate-hardware-config nixos-generate-config /tmp/ivaldi-hardware.nix \
  --target-host nixos@<ivaldi-ip>

ssh -t -o HostKeyAlias=ivaldi-installer nixos@<ivaldi-ip> \
  "sudo nixos-enter --root /mnt -c 'passwd druce'"
ssh -o HostKeyAlias=ivaldi-installer nixos@<ivaldi-ip> \
  'sudo umount -R /mnt && sudo reboot'
```

Merge `/tmp/ivaldi-hardware.nix` into `modules/machines/ivaldi/hardware.nix`
when it differs, and commit it with the re-encrypted secrets. Then delete
Thor's copy of the identity with `rm -r "$extra"`. The root password stays
unset; `sudo` covers it.

## First boot

Remove the USB, then `ssh druce@ivaldi.lan` from Thor.

Druce's shell, Neovim and CLI [dotfiles](dotfiles.md) are already in place.
The first interactive shell and the first `nvim` download their plugins.

## Rebuild and update

Rebuild from Thor's checkout. Thor builds and signs the system, then copies it
over SSH. Thor's shell aliases pull first: `uu-ivaldi`, `uu-thor`, and `uu`
for both. After a successful switch, each alias runs `agentik update` on its
host (as `agent` on Ivaldi), then `needs-reboot`, which reports whether the
kernel, initrd, or kernel modules changed since boot.

```sh
nixos-rebuild switch --flake .#Ivaldi \
  --target-host druce@ivaldi.lan --ask-sudo-password
nix flake update   # a GitHub Action also does this daily
```

Ivaldi cleans its Nix store every night, deleting generations older than
seven days. `nixgc-ivaldi` on Thor runs a cleanup right away.

If Ivaldi rejects a path as lacking a signature, Thor built it before the
signing key existed. Sign the closure, then rerun the rebuild:

```sh
sudo nix store sign --key-file /etc/nix/thor-signing-key --recursive \
  "$(nix build --no-link --print-out-paths \
    .#nixosConfigurations.Ivaldi.config.system.build.toplevel)"
```

## T3 Code

This flake owns `t3`; skip the upstream `curl | sh` installer and never run it
as root. `nixos-rebuild` updates the command, while `t3 update` updates the
server runtime that `t3 service install` pins under `~/.t3`.

T3 and every agent it starts run as the unprivileged `agent` user
([ADR 7](adr/0007-run-t3-code-as-an-unprivileged-user-on-ivaldi.md)), never as
`druce`. Log in as `agent` directly from Thor; the SSH session is a full
login session, so `systemctl --user` works:

```sh
ssh agent@ivaldi.lan
```

The lingering user service keeps running after logout and starts at boot.
Do agent work in that session. Druce cannot read `/home/agent`, and `agent`
cannot use `sudo`.
TCP `3773` is open for pairing over the LAN and the tailnet; T3 Connect does not
need it, so keep it unforwarded on the router.

In the `agent` session, authenticate at least one provider before starting a
thread:

```sh
claude auth login
codex login
gh auth login          # fine-grained token, so agents can open pull requests
pi                     # then /login, for Pi as a provider
agentik install -a     # Agent Kit; rerun `agentik update` after rebuilds

t3 up --lan            # LAN access; installs the service
t3 pair                # pair Thor's app or the phone at http://ivaldi.lan:3773
# t3 up --connect      # optional remote access through T3 Connect
t3 status
t3 service status
```

With T3 Connect, sign in to the same account on the phone or Thor's desktop app
and choose the Ivaldi environment.

T3's headless Chrome runs through nix-ld instead of `t3 browser setup`. If a
browser tab names a missing library, add it to `programs.nix-ld.libraries`
in `modules/machines/ivaldi/agent.nix` and rebuild.
Keep the browser sandbox on unless it is itself the blocker
(`T3CODE_SERVER_BROWSER_SANDBOX=0`).

## Tailscale

Ivaldi joins the tailnet for SSH and T3 from anywhere
([ADR 11](adr/0011-reach-hosts-over-tailscale.md)). After the first rebuild
with Tailscale, log in once as druce and open the printed URL:

```sh
sudo tailscale up
```

In the Tailscale admin console, disable key expiry for Ivaldi. Then reach it
as `ssh druce@ivaldi`, `ssh agent@ivaldi`, or `http://ivaldi:3773` from any
tailnet device with MagicDNS. Pair the phone's T3 app over the tailnet with
`t3 pair` in an agent session.

## Home lab

Caddy serves `*.home.druce.dev` on 443 behind an Authelia login, on the LAN
and over the tailnet
([ADR 12](adr/0012-serve-the-home-lab-behind-caddy-and-authelia.md)).
Before the first rebuild with it:

1. In deSEC, create the domain `home.druce.dev` with the records
   `@ A 192.168.1.5` and `* A 192.168.1.5`, and a token limited to that
   domain.
2. In Namecheap's Advanced DNS for `druce.dev`, add NS records for host
   `home` pointing to `ns1.desec.io` and `ns2.desec.org`.
3. Create the two secrets from Thor:

   ```sh
   cd secrets
   nix run github:ryantm/agenix -- -i ~/.ssh/id_thor -e desec.age
   # DESEC_TOKEN=<token>
   nix run nixpkgs#authelia -- crypto hash generate argon2
   nix run github:ryantm/agenix -- -i ~/.ssh/id_thor -e authelia-users.age
   ```

   `authelia-users.age` holds one entry per person; each person generates
   their own digest:

   ```yaml
   users:
     druce:
       displayname: Druce
       password: "<argon2 digest>"
       email: contact@druce.dev
     <wife>:
       displayname: <Name>
       password: "<argon2 digest>"
       email: <email>
   ```

After the rebuild, approve the `192.168.1.5/32` route for Ivaldi in the
Tailscale admin console. Open `https://home.druce.dev`, log in, and register
a passkey or TOTP; the verification code is in
`/var/lib/authelia-main/notifications.txt` (`sudo cat`).

Home Assistant runs at `https://ha.home.druce.dev` with its own login, not
Authelia's, so the companion app works. Finish onboarding there, create an
account for each person, and enable multi-factor authentication in each
profile.

To add a service, give it its own module under
`modules/machines/ivaldi/services/`, like
`homepage.nix`: run it on a local port and add a Caddy virtual host with
`useACMEHost = "home.druce.dev"` and `import authelia` before
`reverse_proxy`.

## Secrets

Secrets live in `secrets/`, encrypted to Ivaldi's age key and druce's Thor SSH
key. [Installing](#install-from-thor) creates the age key. Edit a secret from
that directory:

```sh
cd secrets
nix run github:ryantm/agenix -- -i ~/.ssh/id_thor -e mysecret.age
```

Reference it from `modules/machines/ivaldi/agenix.nix`:
`age.secrets.mysecret.file = ../../../secrets/mysecret.age;`
