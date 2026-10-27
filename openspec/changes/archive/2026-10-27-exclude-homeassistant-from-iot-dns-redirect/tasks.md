# Tasks

## 1. Router DNS redirect exception

- [x] 1.1 Restore the TCP and UDP IoT DNS PREROUTING redirects in `nix/hosts/router/_firewall.nix`, excluding source `10.0.40.3` from both rules; verify the router NixOS configuration evaluates successfully with `nix eval .#nixosConfigurations.router.config.system.build.toplevel.drvPath`.
- [x] 1.2 Format the Nix changes with `nix fmt` and review the resulting diff to confirm only the intended router rules changed.

## 2. Runtime verification

- [x] 2.1 Deploy the router configuration through the normal operator workflow and verify Home Assistant's TCP and UDP DNS queries to a public resolver are not redirected.
- [x] 2.2 Verify another IoT client still has both TCP and UDP port-53 requests redirected and audited by the router.
- [x] 2.3 Trigger or observe Home Assistant certificate renewal and verify it completes successfully using the Cloudflare DNS-01 challenge.
