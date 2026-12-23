# fraude

Tanix TX6 TV box (Allwinner H6, 2 GB RAM, 14 GB eMMC). It runs Armbian, with
[system-manager](https://github.com/numtide/system-manager) on top instead of
NixOS. Kernel and bootloader stay Armbian's, so a bad config cannot brick it.

## Deploy

```sh
rebuild-fraude   # alias, once the desktop has been rebuilt
# or
hosts/fraude/deploy.sh --override-input personal path:/home/ayaneso/nix-personal
```

The desktop evaluates, the box downloads and builds, then sudo asks for the
password there. Use `FRAUDE_HOST=<ssh host>` to go over the LAN, e.g. when a
change touches Tailscale.

## Roll back

On the box:

```sh
P=/nix/var/nix/profiles/system-manager-profiles/system-manager
sudo $(which nix-env) -p $P --rollback && sudo $P/bin/activate
```

## Not managed from here

Redo these by hand after a reflash:

- users, passwords and `~/.ssh/authorized_keys`
- Wi-Fi and the static IP (NetworkManager keeps the Wi-Fi password in the same file)
- the Tailscale login: `tailscale up`
- installing Nix itself

## Notes

- `compat.nix` stubs NixOS options that system-manager lacks. If a shared module
  fails with "option does not exist", it either gets a stub there or is not
  usable on this host.
- Do not enable `mine.services.openssh` here, it turns password logins on.
- The account name and git identity come from `fraude.nix` in the `personal` input.
