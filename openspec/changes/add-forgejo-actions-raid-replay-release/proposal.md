## Why

Raid Replay needs a repeatable trusted release path that applies database schema changes before making application images eligible for GitOps deployment. Forgejo currently disables Actions, leaving migrations operator-controlled and preventing the release pipeline from safely gatekeeping image publication.

## What Changes

- Enable Forgejo Actions for private trusted repositories and provide a repository-scoped Kubernetes runner for Raid Replay release work.
- Build a Raid Replay migration bundle as a pipeline artifact, execute it against the generated production PostgreSQL database connection, and publish the Web and Worker images only after migration success.
- Keep Argo CD as the Kubernetes reconciler and Argo CD Image Updater as the only automation that writes resulting image digests to `home-ops`.
- Restrict the release runner's network and credentials to the Forgejo endpoint and registry, cluster DNS, and the Raid Replay PostgreSQL service; do not grant Kubernetes or Argo CD write authority.
- Define an expand/deploy/contract schema-compatibility policy for releases and rollback.

## Capabilities

### New Capabilities
- `forgejo-actions-raid-replay-release`: Private Forgejo Actions execution and migration-gated Raid Replay image publication for GitOps delivery.

### Modified Capabilities

- `raid-replay-deployment`: Replace the operator-run database-migration prerequisite with the trusted migration-gated release workflow.

## Impact

- Updates the Forgejo NixOS service configuration and adds GitOps-managed runner, network-policy, secret-reference, and Image Updater configuration.
- Requires a migration-bundle interface and trusted release workflow in the separate private Raid Replay repository; that repository is not available in this planning home.
- Requires operator-managed Forgejo runner-registration and registry-read credentials without committing credential material.
- Updates the archived Raid Replay deployment release prerequisite and adds a dependency on Forgejo Actions support.
