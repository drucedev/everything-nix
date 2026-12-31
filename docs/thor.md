# Install Thor

Start with [host.nix](../modules/machines/thor/host.nix) for machine defaults.
Thor selects the [workstation profile](../modules/profiles/workstation.nix)
and [features](../modules/features/) for Niri, Hyprland, the greeter, NVIDIA,
development and T3 access. The output name and Wi-Fi interface stay in
`host.nix`. See [shared NixOS settings](../modules/platforms/nixos/) and
[package definitions](../modules/packages.nix).

Thor selects [Druce's environments](../modules/users/druce/) for CLI,
desktop, development, agents and interactive Zsh rebuild aliases. Personal
programs such as Ghostty, Zed, Pi and T3 Code come from
`/etc/profiles/per-user/druce`. Niri session helpers stay system-wide.

NixOS desktop, x86_64-linux. Have an [Agent Kit token](#agent-kit-token) ready:
the installer needs it to fetch the private input. From the NixOS minimal
installer (UEFI boot, flakes enabled), run everything in one root shell:

```sh
sudo -i

# Paste or type the token; Nix reads it from the environment.
read -rs token
export NIX_CONFIG="access-tokens = github.com=$token"
unset token

# Keep the checkout outside /mnt; disko mounts the target system there.
git clone <repo-url> /tmp/everything-nix
cd /tmp/everything-nix

# Confirm this is the whole target disk, never a partition:
lsblk -o NAME,PATH,SIZE,TYPE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS
readlink -f /dev/disk/by-id/nvme-KINGSTON_SKC3000D2048G_50026B768629E5B7

# WARNING: erases the disk configured in modules/machines/thor/disk.nix.
nix run github:nix-community/disko#disko -- \
  --mode destroy,format,mount \
  --flake .#Thor

# nixos-install prompts for the root password.
nixos-install --flake .#Thor --root /mnt
nixos-enter --root /mnt -c 'passwd druce'

# Keep the token for rebuilds on the installed system.
printf '%s\n' "$NIX_CONFIG" |
  install -D -m 0400 /dev/stdin /mnt/etc/nix/access-tokens.conf
nixos-enter --root /mnt -c 'chown druce /etc/nix/access-tokens.conf'

cd /
umount -R /mnt
reboot
```

After first boot, clone a persistent checkout to rebuild from:

```sh
git clone <repo-url> "$HOME/everything-nix"
```

The first boot already installed Druce's [dotfiles](dotfiles.md).

## Signing key

Thor signs its builds so Ivaldi accepts them. Before the first rebuild that
includes `nix.settings.secret-key-files`, create the root-only key and put its
public half in `modules/machines/ivaldi/host.nix`:

```sh
sudo sh -c 'umask 077; nix key generate-secret --key-name thor-1 > /etc/nix/thor-signing-key'
sudo sh -c 'nix key convert-secret-to-public < /etc/nix/thor-signing-key'
```

## Agent Kit token

The flake pins the private `drucedev/agent-kit`, and Nix fetches `github:`
inputs only with a token from its own configuration. Create a fine-grained
GitHub token with read-only Contents access to that repository alone. The
install steps above store it in `/etc/nix/access-tokens.conf`, which Thor's
`nix.conf` includes. To replace it later:

```sh
read -rs token
printf 'access-tokens = github.com=%s\n' "$token" |
  sudo install -m 0400 -o druce -g root /dev/stdin /etc/nix/access-tokens.conf
unset token
```

CI needs its own token, as the repository secret `PRIVATE_REPOS_TOKEN`, with
read-only Contents access to `agent-kit` and `pid-mono`.

After each rebuild that changes `agentik`, run `agentik update`; the first time, run
`agentik install`.

## Rebuild and update

```sh
sudo nixos-rebuild switch --flake .#Thor
needs-reboot       # reports whether the kernel, initrd, or modules changed
nix flake update   # a GitHub Action also does this daily
```

`uu-thor` pulls, rebuilds, runs `agentik update`, and runs `needs-reboot` in
one step.

Nothing cleans Thor's Nix store automatically, so it never competes with a
game. Run `nixgc` when you want the space back: it keeps the ten newest
system generations, deletes what is unused and links duplicate files.
`nixgc-ivaldi` does the same on Ivaldi.

## Pi Roam

[Pi Roam](https://pi.dev/roam) on Thor is a coding tool to tinker with. It
shares only its package with the family's Pi Roam on Ivaldi. After the first
rebuild that includes it, install Agent Kit into it, then start it:

```sh
agentik install roam
pi-roam
```

Open the link it prints in Brave and sign in to a model provider. From then on,
**Pi Roam** in the app launcher starts it if needed and opens it in its own
window. If that window asks you to sign in, run `pi-roam login --link` and open
the new link in Brave.

It listens only on Thor and runs in the background until `pi-roam stop` or a
shutdown. Its agents run as `druce`, with access to all of Druce's files.

Pi Roam changes itself through plugins, since its own files are in the
read-only Nix store. Ask it to make one, or start one yourself:

```sh
pi-roam plugin new <folder> --name <name> --description <text>
```

If a plugin breaks it, run `pi-roam plugin off <name>`.

A rebuild that changes Pi Roam takes effect after `pi-roam restart`.

## T3 Code mobile

Thor pins T3 Code to TCP `3773` (`T3CODE_PORT`) and opens it on the Wi-Fi
interface `wlo1`. After rebuilding, quit T3 Code, log out and back in, relaunch
it, then pair from the phone on the same network.

The port is open on every Wi-Fi network Thor joins, so keep T3's
authentication on. No router forwarding is needed. If another process holds
`3773`, T3 fails to bind instead of picking another port.

## Tailscale

Thor joins the tailnet so the phone reaches its T3 from anywhere
([ADR 11](adr/0011-reach-hosts-over-tailscale.md)); `3773` is open on
`tailscale0` too. After the first rebuild with Tailscale, run once and open
the printed URL:

```sh
sudo tailscale up
```

In the Tailscale admin console, disable key expiry for Thor. The phone then
reaches T3 at `http://thor:3773` with MagicDNS.

## Quickshell

Thor installs Quickshell. Install [Bilskirnir](https://github.com/drucedev/bilskirnir)
separately; Niri starts it at login.

## Hyprland

Niri is the configured NixOS default, but the greeter preselects each account's
last session. Select Niri on an account's first login and after using Hyprland.
Pick Hyprland in the session list to play with tearing
([ADR 21](adr/0021-offer-hyprland-beside-niri-on-thor.md)).
Run Counter-Strike 2 fullscreen on DP-5 with nothing drawn over it; if it does
not tear, check `tearingBlockedBy`:

```sh
hyprctl monitors
```

## Secrets

No age key is needed to install. When adding secrets, generate the key, paste
the public key it prints under `thor` in `secrets/secrets.nix`, then edit a
secret. `-pq=false` matters: age cannot encrypt one secret to both a
post-quantum key and an SSH key.

```sh
sudo install -d -m 0700 /var/lib/agenix
sudo nix shell nixpkgs#age -c \
  age-keygen -pq=false -o /var/lib/agenix/age-key
cd secrets
nix run github:ryantm/agenix -- -e mysecret.age
```

Reference it from `modules/machines/thor/agenix.nix`:
`age.secrets.mysecret.file = ../../../secrets/mysecret.age;`
