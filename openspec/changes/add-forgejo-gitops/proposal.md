## Why

`home-ops` currently depends on SourceHut for its primary Git remote and Argo CD source. A self-hosted Forgejo instance keeps internal infrastructure repositories and GitOps reconciliation available on the home network and Tailscale while retaining GitHub as an off-site recovery mirror.

## What Changes

- Provision a dedicated NixOS Forgejo VM on the server network, using the existing `git.internal.paulfriedrich.me` address at `10.0.60.8`.
- Expose the Forgejo web interface only on the internal network and Tailscale, and serve Git over Forgejo SSH on TCP port 2222 while preserving administrative OpenSSH on TCP port 22.
- Configure private-by-default Forgejo repositories without LFS or Forgejo Actions.
- Back up Forgejo service state and Git repositories with the established Restic backup pattern.
- Migrate `home-ops` history and Argo CD Git sources from SourceHut to Forgejo using a manually managed shared write-capable SSH deploy key for Argo CD and Argo CD Image Updater.
- Retain GitHub as the sole disaster-recovery mirror and retire the SourceHut repository after a verified cutover.

## Capabilities

### New Capabilities
- `forgejo-gitops`: Internal Forgejo hosting, recovery, and Argo CD GitOps integration for the `home-ops` repository.

### Modified Capabilities
- `home-argo-helm-chart`: The self-managing and root Argo CD applications must source the repository from the internal Forgejo SSH endpoint rather than SourceHut.

## Impact

- Adds a Proxmox VM declaration, a NixOS host and encrypted host-secret definition, a DHCP reservation, and uses the existing internal DNS and Tailscale firewall address for Git.
- Changes Argo CD repository URLs and SSH known-host configuration in `kubernetes/clusters/home-argo/` and the root ApplicationSet source configuration in `kubernetes/infrastructure/root/`.
- Requires a one-time operator migration to create the Forgejo repository, install the deploy key, seed Argo CD credentials, mirror Git history, validate reconciliation and Image Updater write-back, configure GitHub mirroring, and delete SourceHut.
