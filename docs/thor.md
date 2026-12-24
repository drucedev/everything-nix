# Install Thor

Start with [host.nix](../modules/machines/thor/host.nix) for machine defaults.
Thor selects the [workstation profile](../modules/profiles/workstation.nix)
and [features](../modules/features/) for Niri, the greeter, NVIDIA,
development and T3 access. The output name and Wi-Fi interface stay in
`host.nix`. See [shared NixOS settings](../modules/platforms/nixos/) and
[package definitions](../modules/packages.nix).

Thor selects [Druce's environments](../modules/users/druce/) for CLI,
desktop, development, agents and interactive Zsh rebuild aliases. Personal
programs such as Ghostty, Zed, Pi and T3 Code come from
`/etc/profiles/per-user/druce`. Niri session helpers stay system-wide.
After switching from system-wide packages, log out and back in to refresh
the desktop and shell search paths.

NixOS desktop, x86_64-linux. From the NixOS minimal installer (UEFI boot, flakes
enabled):

```sh
# Keep the checkout outside /mnt; disko mounts the target system there.
git clone <repo-url> /tmp/everything-nix
cd /tmp/everything-nix

# Confirm this is the whole target disk, never a partition:
lsblk -o NAME,PATH,SIZE,TYPE,MODEL,SERIAL,FSTYPE,MOUNTPOINTS
readlink -f /dev/disk/by-id/nvme-KINGSTON_SKC3000D2048G_50026B768629E5B7

# WARNING: erases the disk configured in modules/machines/thor/disk.nix.
sudo nix run github:nix-community/disko#disko -- \
  --mode destroy,format,mount \
  --flake .#Thor

# nixos-install prompts for the root password.
sudo nixos-install --flake .#Thor --root /mnt
sudo nixos-enter --root /mnt -c 'passwd druce'
cd /
sudo umount -R /mnt
sudo reboot
```

After first boot, clone a persistent checkout to rebuild from:

```sh
git clone <repo-url> "$HOME/everything-nix"
```

For an existing Stow setup, use the matching Git revision for each handoff:
[CLI](dotfiles.md#phase-5b-thor-cli-files) at `5a3c944`,
[Zsh](dotfiles.md#phase-5c-thor-zsh) at `7f19731`,
[editors and writable settings](dotfiles.md#phase-5d-thor-editors-and-writable-settings)
at `3945c54`, then [desktop files](dotfiles.md#phase-5e-thor-desktop-files).

On a **fresh install**, skip the handoffs. Only Niri still needs Stow. Do
this before the first Niri login, which can create a conflicting default.
From the original dotfiles checkout at `08cdcd2`, inspect the dry run,
then repeat without `--simulate` if it shows no conflicts:

```sh
mkdir -p "$HOME/.config/niri"
stow --simulate --verbose --no-folding -d "$PWD/linux/.config" -t "$HOME/.config/niri" niri
```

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
inputs only with a token from its own configuration. Create a fine-grained GitHub token with read-only Contents access to that
repository alone, then store it where Nix reads it:

```sh
read -rs token
printf 'access-tokens = github.com=%s\n' "$token" |
  sudo install -m 0400 -o druce -g root /dev/stdin /etc/nix/access-tokens.conf
unset token
```

The first rebuild after adding the include passes the token by hand, because
the running `nix.conf` does not include the file yet:

```sh
sudo nixos-rebuild switch --flake .#Thor \
  --option access-tokens "$(sed -n 's/^access-tokens = //p' /etc/nix/access-tokens.conf)"
```

Add the same token as the repository secret `AGENT_KIT_TOKEN` for CI. After
each rebuild that changes `agentik`, run `agentik update`; the first time, run
`agentik install`.

## Rebuild and update

```sh
sudo nixos-rebuild switch --flake .#Thor
needs-reboot       # reports whether the kernel, initrd, or modules changed
nix flake update   # a GitHub Action also does this daily
```

`uu-thor` pulls, rebuilds, runs `agentik update`, and runs `needs-reboot` in
one step.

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
separately; the Niri dotfiles start it at login.

## Secrets

No age key is needed to install. When adding secrets, generate the key, paste
the public key under `thor` in `secrets/secrets.nix`, then edit a secret:

```sh
sudo age-keygen -o /var/lib/agenix/age-key
sudo age-keygen -y /var/lib/agenix/age-key
cd secrets
nix run github:ryantm/agenix -- -e mysecret.age
```

Reference it from `modules/machines/thor/agenix.nix`:
`age.secrets.mysecret.file = ../../../secrets/mysecret.age;`
