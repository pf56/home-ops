## 1. Forgejo VM and service

- [x] 1.1 Add the fixed-MAC Proxmox `forgejo` VM on `vmbr0` with UEFI, a virtio disk, and capacity appropriate for the small internal repositories.
- [x] 1.2 Add the `forgejo` NixOS den host, disk configuration, and facter report using the established server VM patterns.
- [x] 1.3 Configure native Forgejo with SQLite, private-by-default repositories, disabled registration, disabled LFS and Actions, HTTPS at `git.internal.paulfriedrich.me`, and built-in Git SSH on TCP 2222.
- [x] 1.4 Preserve OpenSSH administration on TCP 22 and allow HTTPS and Forgejo SSH through the host firewall while the router permits office-network and Tailscale access.
- [x] 1.5 Add the matching server-VLAN DHCP reservation for `10.0.60.8`; retain and validate the existing internal Git DNS record and Tailscale firewall allowance.
- [x] 1.6 Configure scheduled Forgejo dumps and Restic backup with existing retention settings, backed by encrypted Restic configuration without adding plaintext credentials.

## 2. Argo CD Forgejo source

- [x] 2.1 Determine and configure the pinned Argo CD Image Updater `v1.2.2` mechanism for Git write-back using the shared Argo repository credential.
- [x] 2.2 Operator: manually add an Argo CD repository credential for the private Forgejo `home-ops` repository using one repository-scoped read/write deploy key.
- [x] 2.3 Replace SourceHut URLs in the self-managing Argo CD Application, root Application, and root ApplicationSet values with the Forgejo SSH port-2222 URL.
- [x] 2.4 Replace SourceHut SSH known-host entries with the bracketed Forgejo port-2222 host key entry.
- [x] 2.5 Render and validate the home Argo and root charts, confirming all Git source fields use Forgejo and existing Argo CD resource identities remain unchanged.

## 3. Migration and recovery

- [x] 3.1 Run Nix formatting and deterministic Nix, OpenTofu, Helm, and OpenSpec validation for the declarative changes.
- [x] 3.2 Operator: provision the Forgejo VM, create the administrative owner and private `home-ops` repository, and register the shared repository-scoped deploy key without exposing its private material.
- [x] 3.3 Operator: while SourceHut remains active, synchronize the manually managed Argo credential, verify port-2222 SSH host verification, and confirm Argo CD and Image Updater can authenticate to Forgejo.
- [x] 3.4 Operator: mirror all `home-ops` refs to Forgejo, push the source-transition revision to both remotes, and synchronize Argo CD from Forgejo.
- [x] 3.5 Operator: verify self-management, root ApplicationSets, generated applications, and an Image Updater Git write-back commit are Synced and Healthy through Forgejo.
- [ ] 3.6 Operator: verify Forgejo dump restoration prerequisites and that GitHub contains the complete `home-ops` mirror; set Forgejo as the primary local remote.
- [ ] 3.7 Operator: delete SourceHut only after every migration validation succeeds; retain the local rollback checkout and GitHub mirror.
