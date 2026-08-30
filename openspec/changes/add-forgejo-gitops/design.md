## Context

See [proposal.md](proposal.md) for motivation. The repository creates NixOS hosts through den, dedicated Proxmox VMs through OpenTofu, and GitOps applications through a self-managing Argo CD Helm wrapper. Argo CD presently reads `home-ops` from SourceHut over SSH; its root chart also supplies the repository URL consumed by the infrastructure and application ApplicationSets.

DNS already assigns `git.internal.paulfriedrich.me` to `10.0.60.8`, and the router already permits Tailscale access to that address, but no current VM or NixOS host owns it. Existing server hosts use NixOS service modules, Nginx with ACME, SOPS-managed configuration, and Restic backups.

## Goals / Non-Goals

**Goals:**

- Establish Forgejo as the primary private Git host for `home-ops` and small internal repositories.
- Preserve independent administrative SSH and provide Git SSH at the explicit port-2222 endpoint.
- Move all Argo CD reads and Image Updater writes to Forgejo without a GitOps outage.
- Preserve a recoverable service-state backup and a GitHub Git-history mirror before SourceHut is retired.

**Non-Goals:**

- Git LFS, Forgejo Actions, runners, public Internet access, SSO, or mail delivery.
- Automating Forgejo organization, user, repository, or deploy-key creation through NixOS.
- Automatically mirroring every Forgejo repository to GitHub; this change covers `home-ops` only.

## Decisions

### Dedicated NixOS VM reuses the Git service address

Add a `forgejo` Proxmox VM on `vmbr0` and a matching NixOS den host. Give the VM a fixed NIC MAC address and add the matching server-VLAN DHCP reservation for `10.0.60.8`; retain the existing `git.internal.paulfriedrich.me` DNS record and Tailscale firewall allowance. The host follows the existing UEFI, virtio disk, QEMU guest, server-base, SOPS, Nginx, ACME, and Restic patterns used by the current service VMs.

This reclaims the historical Git address without expanding DNS or router policy. Assigning the MAC in the VM declaration avoids an address-dependent deployment race.

### Native Forgejo with SQLite and a service-owned dump

Use the NixOS Forgejo module with SQLite, private-by-default registration and repository settings, and disabled LFS and Actions. Use the module's scheduled Forgejo dump facility, write dumps below the existing backup location, and back that location up through Restic with the established retention schedule.

SQLite is adequate for a small internal forge and keeps the VM independent of a separate database service. The Forgejo dump is the recovery unit because it captures database metadata, repositories, and generated service secrets consistently; a raw live database copy is not the primary restore path. PostgreSQL was considered but adds an unnecessary service and backup surface for this workload.

### Forgejo owns Git SSH on TCP 2222

Configure Forgejo's built-in SSH server to listen on TCP 2222 and advertise that same port in clone URLs. Keep the inherited OpenSSH service on TCP 22 for administration. Allow Forgejo HTTPS and TCP 2222 only over the server VLAN and Tailscale paths allowed by the router and host firewalls.

Serving Forgejo SSH on 22 would conflict with administrative OpenSSH. Integrating Forgejo keys into OpenSSH was considered, but it adds authorization-hook complexity without providing value for the selected topology.

### One encrypted Argo repository credential

Create one write-capable Forgejo deploy key for `home-ops`. Store its private material in the existing secret-management system and materialize it as the Argo CD repository credential, with the Forgejo port-2222 host key in Argo CD known-host configuration. Configure Argo CD Image Updater to use that same credential material for Git write-back; validate the exact credential-reference mechanism against the pinned Image Updater version.

This intentionally accepts a shared identity because both workloads administer the same GitOps repository. Separate read and write keys were rejected as unnecessary operational complexity for the stated scope. The key is repository-scoped rather than an account-wide user key.

### Two-phase source migration preserves rollback

Create and validate the Forgejo repository and Argo credential while Argo CD continues to read SourceHut. Mirror the full `home-ops` Git history and refs to Forgejo, then make one transition commit that changes the Argo self-management, root, ApplicationSet, and known-host configuration. Push the transition revision to Forgejo before Argo uses it.

Keep SourceHut intact until Forgejo cloning, Argo synchronization, Image Updater push-back, dump restoration prerequisites, and the GitHub mirror all pass. GitHub remains the only off-site Git-history mirror after the transition; no automatic mirroring mechanism is introduced by this change.

## Risks / Trade-offs

- **[A shared Argo key can write `home-ops`]** -> Restrict it to a single private repository, store it only in the approved secret system, and avoid reuse by human users or other repositories.
- **[Argo switches sources before a usable Forgejo revision exists]** -> Seed credentials and mirror the transition revision before changing the live Application source; retain SourceHut until validation is complete.
- **[The Forgejo VM is unavailable]** -> Restore Forgejo from Restic-hosted dumps or recover Git history from GitHub; preserve a local checkout for emergency bootstrap.
- **[GitHub mirror lags]** -> Verify the GitHub remote contains the same required refs before SourceHut deletion and document its maintenance procedure.
- **[Port-2222 SSH host verification differs from port 22]** -> Record the bracketed `host:port` Forgejo host-key entry in Argo CD and validate clone URLs from a client before cutover.
- **[Internal-only exposure is bypassed by broad firewall rules]** -> Explicitly scope host and router firewall policy to the server network and Tailscale, then test that no WAN route is configured.

## Migration Plan

1. Add the declarative VM, host, network reservation, Forgejo service, SSH endpoint, and backup configuration. Validate Nix, OpenTofu, and rendered service configuration before applying it.
2. An operator provisions the VM, creates the Forgejo administrative owner and private `home-ops` repository, and installs the repository-scoped deploy key. Credentials remain outside the repository.
3. Add and synchronize the secret-backed Argo CD repository credential and Forgejo SSH known host while SourceHut remains the active source. Confirm Argo CD and Image Updater can authenticate to Forgejo without switching applications.
4. Mirror all Git refs to Forgejo, push the source-transition revision to both SourceHut and Forgejo, and synchronize Argo CD. Confirm self-management, root ApplicationSets, and generated applications are healthy.
5. Trigger or wait for an Image Updater update and verify the shared identity commits to Forgejo. Verify a current Forgejo dump can be recovered according to the documented procedure and that GitHub contains the complete `home-ops` mirror.
6. Set Forgejo as the primary local remote, retain GitHub as the sole mirror, and delete SourceHut only after all validations pass.

Rollback before SourceHut deletion consists of restoring SourceHut URLs and known-host configuration from the last working local checkout, applying the home Argo bootstrap render with an administrative kubeconfig, and synchronizing back to SourceHut. Forgejo and GitHub history are retained for later diagnosis. After SourceHut deletion, rollback is service restoration from Forgejo backup or GitHub history recovery rather than source switching.
