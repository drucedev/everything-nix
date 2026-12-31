# Install Ivaldi

Start with [host.nix](../modules/machines/ivaldi/host.nix) for machine defaults.
Ivaldi selects the [development](../modules/features/development.nix) feature,
not the workstation profile.
The [machine directory](../modules/machines/ivaldi/) also holds
access, resource limits, T3 Code and home-lab services.
See [shared NixOS settings](../modules/platforms/nixos/) and
[package definitions](../modules/packages.nix).

Headless NixOS home server, x86_64-linux: UEFI, GPT with an ESP, systemd-boot.
Ivaldi installs the shell tools system-wide so Druce and root
can both use bat, lsd, fzf, zoxide, fastfetch, Starship, btop and
Neovim. No Cliamp, Proton Pass CLI or Zed is selected.
Development tools, `tmux`, `age`, Pi, Claude Code, Open Code Review (`ocr`),
Agent Kit's `agentik`, and the T3 Code server (`t3`) with its provider CLIs
stay system-wide for the T3 service and SSH sessions.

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
   mapping `ivaldi.lan` to it. The firewall opens SSH and HTTPS only on the wired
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

Druce's shell, Neovim and CLI [dotfiles](dotfiles.md) are already in place,
plugins included.

Finish Home Assistant's onboarding as soon as `https://ha.home.druce.dev`
loads, before [joining the tailnet](#tailscale): until then, anyone who can
reach it can create the owner account. Then create an account for each person
and enable multi-factor authentication in each profile.

## Rebuild and update

Rebuild from Thor's checkout. Thor builds and signs the system, then copies it
over SSH. Thor's shell aliases pull first: `uu-ivaldi`, `uu-thor`, and `uu`
for both. After a successful switch, each alias runs `agentik update` on its
host, then `needs-reboot`, which reports whether the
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

T3 and every agent it starts run as `druce`
([ADR 18](adr/0018-run-t3-code-as-druce-on-ivaldi.md)). The user service keeps
running after logout and starts at boot. `sudo` does not work in T3's terminals;
use an SSH session.

T3 listens on Ivaldi only, and Caddy serves it at `https://t3.home.druce.dev`,
so finish the [home lab](#home-lab) setup first. Then set it up over SSH as
`druce`, authenticating at least one provider before starting a thread:

```sh
claude auth login
codex login
gh auth login -p ssh   # lets agents push and open pull requests as you
ssh -T git@github.com  # check and accept GitHub's host key once
pi                     # then /login, for Pi as a provider
agentik install -a     # Agent Kit; rerun `agentik update` after rebuilds

t3 service install     # installs and starts the service
t3 pair                # pair a device; enter the code at https://t3.home.druce.dev
# t3 up --connect      # optional remote access through T3 Connect
t3 status
t3 service status
```

A device that is already paired only needs the address added under **Settings →
Environments → Add route**.

With T3 Connect, sign in to the same account on the phone or Thor's desktop app
and choose the Ivaldi environment.

T3's headless Chrome runs through nix-ld instead of `t3 browser setup`. If a
browser tab names a missing library, add it to `programs.nix-ld.libraries`
in `modules/machines/ivaldi/services/t3code.nix` and rebuild.
Keep the browser sandbox on unless it is itself the blocker
(`T3CODE_SERVER_BROWSER_SANDBOX=0`).

## Tailscale

Ivaldi joins the tailnet for SSH and its web services from anywhere
([ADR 11](adr/0011-reach-hosts-over-tailscale.md)). After the first rebuild
with Tailscale, log in once as druce and open the printed URL:

```sh
sudo tailscale up
```

In the Tailscale admin console, disable key expiry for Ivaldi. Then reach it
as `ssh druce@ivaldi` from any tailnet device with MagicDNS. The
[home lab](#home-lab) and T3 Code keep their usual addresses.

## Home lab

Caddy serves `home.druce.dev` and `*.home.druce.dev` on 443, on the LAN and
over the tailnet ([ADR 12](adr/0012-serve-the-home-lab-behind-caddy-and-authelia.md)).
There is no shared login; services that need one bring their own
([ADR 19](adr/0019-leave-home-lab-logins-to-each-service.md)).
A reinstall keeps the DNS records and the re-encrypted secret. To set them up
from scratch, before the install:

1. In deSEC, create the domain `home.druce.dev` with the records
   `@ A 192.168.1.5` and `* A 192.168.1.5`, and a token limited to that
   domain.
2. In Namecheap's Advanced DNS for `druce.dev`, add NS records for host
   `home` pointing to `ns1.desec.io` and `ns2.desec.org`.
3. Create the secret from Thor:

   ```sh
   cd secrets
   nix run github:ryantm/agenix -- -i ~/.ssh/id_thor -e desec.age
   # DESEC_TOKEN=<token>
   ```

Once Ivaldi is on the tailnet, approve its `192.168.1.5/32` route in the
Tailscale admin console and open `https://home.druce.dev`.

To add a service, give it its own module under
`modules/machines/ivaldi/services/`, like `homepage.nix`: run it on a local
port and add a Caddy virtual host with `useACMEHost = "home.druce.dev"` and
`reverse_proxy`. If it holds credentials or can control something and has no
login of its own, add Caddy's `basic_auth` before `reverse_proxy`.

## Pi Roam

[Pi Roam](https://pi.dev/roam) is the family assistant at
`https://roam.home.druce.dev`. It runs in the `roam` container, which reaches
the internet but not the home network (except the router's DNS), the tailnet, or
anything else on Ivaldi ([ADR 20](adr/0020-run-pi-roam-in-a-container.md)).
`modules/machines/ivaldi/services/pi-roam.json` sets its plugins; models,
search, people and instructions are set in its UI.

### Set up

If Pi Roam already ran here without the plugins, rebuild and [start over](#start-over)
first.

The assistant's plugins are in the private `drucedev/pid-mono`. On its first
start, the container makes a key for it. Print the public half on Ivaldi:

```sh
sudo cat /var/lib/nixos-containers/roam/home/admin/.ssh/id_ed25519.pub
```

Add it on GitHub under **Settings > Deploy keys** of `pid-mono`, without write
access. Then restart Pi Roam, which installs the plugins:

```sh
sudo systemctl -M roam restart pi-roam
```

Get a one-time owner link, valid for ten minutes, and open the `https` one:

```sh
ssh -t druce@ivaldi.lan sudo systemd-run -M roam -qP -p User=admin \
  /run/current-system/sw/bin/pi-roam --public-host roam.home.druce.dev
```

Never open a shell as `admin` with `nixos-container run`: it runs outside the
container's network limits, with startup files the agents can change.

Then add `roam.home.druce.dev` under **Public address**, so invite links use it.
The guide in `pid-mono`, `packages/pid-roam-assistant/README.md`, covers the
model, the time zone and inviting someone.

### Start over

This removes every Bot, chat, sign-in and key. Move the data out of the
container, where agents could still read it, then follow [Set up](#set-up):

```sh
sudo systemctl stop container@roam &&
  sudo mv -T /var/lib/nixos-containers/roam/home/admin "/var/lib/pi-roam-old-$(date +%s)" &&
  sudo systemctl start container@roam
```

The old data stays in `/var/lib/pi-roam-old-*` until you delete it.

### Back up and restore

Its data and files are in `/var/lib/nixos-containers/roam/home/admin`. Every
night at 04:00 Pi Roam stops briefly while they are copied to
`/var/lib/pi-roam-backup`, which keeps the newest seven copies. They are on the
same disk, so they don't survive its failure. To make one now, such as before
an update, run `sudo systemctl start pi-roam-backup`.

To restore one, use its file name. The data it replaces also moves to
`/var/lib/pi-roam-old-*`:

```sh
sudo systemctl stop container@roam &&
  sudo mv -T /var/lib/nixos-containers/roam/home/admin "/var/lib/pi-roam-old-$(date +%s)" &&
  sudo tar --zstd --numeric-owner -xpf /var/lib/pi-roam-backup/<copy>.tar.zst -C /var/lib/nixos-containers/roam/home &&
  sudo systemctl start container@roam
```

### Update

For the plugins, press **Update** on Pi Roam's Plugins page.

For Pi Roam, a GitHub Action picks up new versions every night if every plugin
loads in them, and the next rebuild installs them. It reads `pid-mono` with the
[CI token](thor.md#agent-kit-token). To update by hand, download the
[release manifest](https://dl.earendil.com/pi-roam/stable/manifest.json) to
`packages/pi-roam/manifest.json` and rebuild. For logs, run
`sudo nixos-container run roam -- journalctl -u pi-roam`.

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
