module: {
  name = "pi-roam";

  nodes.machine =
    { lib, ... }:
    {
      imports = [ module ];

      time.timeZone = "Europe/Berlin";
      # Its certificate comes from Ivaldi's own Caddy module.
      services.caddy.enable = lib.mkForce false;

      virtualisation = {
        cores = 4;
        memorySize = 4096;
        diskSize = 8192;
        # The container maps its users onto the store, which a store shared from the host refuses.
        useBootLoader = true;
        mountHostNixStore = false;
      };
    };

  testScript = ''
    import json

    home = "/var/lib/nixos-containers/roam/home/admin"
    backups = "/var/lib/pi-roam-backup"

    def wait_for_pi_roam():
        machine.wait_until_succeeds("curl -s -o /dev/null http://10.233.1.2:8799", timeout=120)

    wait_for_pi_roam()

    with subtest("Pi Roam reads its config and has a key"):
        listed = json.loads(machine.succeed(
            "systemd-run -M roam -qP -p User=admin /run/current-system/sw/bin/pi-roam plugin list --json"
        ))
        states = {plugin["name"]: plugin["state"] for plugin in listed["plugins"]}
        assert states["pi.coding"] == "off", states
        machine.succeed(f"ssh-keygen -y -P ''' -f {home}/.ssh/id_ed25519")

    with subtest("a backup can be restored and only seven are kept"):
        machine.succeed(f"mkdir -p {backups}", f"touch {backups}/2020-01-0{{1..8}}.tar.zst")
        machine.succeed(f"echo kept > {home}/note")
        machine.succeed("systemctl start pi-roam-backup")
        kept = machine.succeed(f"ls {backups}").split()
        assert len(kept) == 7 and kept[0] == "2020-01-03.tar.zst", kept
        machine.succeed(f"tar --zstd -xOf {backups}/{kept[-1]} admin/note | grep kept")
        wait_for_pi_roam()

    with subtest("Pi Roam starts again after a failed backup"):
        machine.succeed(f"mkdir {backups}/partial")
        machine.fail("systemctl start pi-roam-backup")
        wait_for_pi_roam()
  '';
}
