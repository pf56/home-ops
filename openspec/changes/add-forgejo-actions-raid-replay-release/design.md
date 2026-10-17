## Context

See proposal.md for motivation, `forgejo-actions-raid-replay-release` for the new capability, and the `raid-replay-deployment` delta for the changed release prerequisite. Forgejo is a NixOS VM with private repositories, local package storage, and Actions explicitly disabled. Raid Replay is an Argo CD Helm application that creates its CloudNativePG database and consumes the generated `raid-replay-postgresql-app` Secret; its Web and Worker workloads have Cilium policies that already restrict database access. Argo CD Image Updater writes image updates to `home-ops` `main` through Git credentials.

The separate private Raid Replay source repository is not available here. It must supply the migration bundle and workflow definitions, so this change defines their required interaction with the home-ops configuration rather than their source implementation.

## Goals / Non-Goals

**Goals:**

- Provide a trusted, migration-gated path from a Raid Replay source revision to Image Updater-driven GitOps delivery.
- Keep the runner, database, and deployment credentials on separate least-privilege boundaries.
- Make failure, compatibility, and rollback behavior explicit.

**Non-Goals:**

- Direct Actions writes to Kubernetes, Argo CD, or the `home-ops` Git repository.
- Changing the existing one-chart ownership of the Raid Replay database and workloads.
- Supporting untrusted repositories, forks, or pull-request execution on the production-capable runner.
- Automatic destructive schema cleanup, database backup, high availability, or recovery improvements.

## Decisions

### Enable Forgejo Actions with a repository-scoped Kubernetes release runner

Enable Actions on the existing Forgejo service. Deploy a dedicated runner in Kubernetes and register it only with the private Raid Replay repository. The runner selects a release-specific label; ordinary build and pull-request workflows use a separate runner without database credentials.

Place the release runner in the `raid-replay` namespace so it can consume the operator-generated CloudNativePG application Secret without copying it across namespaces. Add a Cilium policy selecting its runner label that permits DNS, PostgreSQL on the generated read/write Service, and HTTPS to the internal Forgejo origin, which also serves the registry. The runner has no Kubernetes service-account privileges beyond its default identity and receives no Argo CD or `home-ops` Git credential.

The repository is strictly private and trusted, so anyone able to alter a release workflow is already inside the intended production-release trust boundary. A repository-scoped runner is still used to prevent another internal repository from scheduling work with the database connection.

A runner on the Forgejo VM was rejected because the database Service is intentionally cluster-internal. Mounting a host Docker socket or using privileged Docker-in-Docker was rejected because it expands the runner from repository-scoped release authority to host or node authority. The selected runner executor and image builder must run without a host Docker socket or privileged container; validate required Forgejo Actions compatibility before accepting an alternative.

The operator verified the Forgejo Runner 13 OCI image against Forgejo 15.0.9 in a disposable trusted repository, using rootless Podman 5.8.7 for job containers and image building. Pin the runner image to `data.forgejo.org/forgejo/runner@sha256:874c731a92850983e43f24dfe5a92a686092441324dd8844de28d3aac71b09fc`; do not deploy the mutable `:13` tag.

The runner pod uses Kubernetes user namespaces (`hostUsers: false`) to support nested rootless Podman. The Podman sidecar uses a Talos-distributed `Localhost` seccomp profile with a default-deny syscall policy and explicit rules for user-namespace creation and namespace-local mount operations; it does not use `Unconfined`. The sidecar remains non-root and drops all capabilities except `SETUID` and `SETGID`, which its user-namespace mapping helpers require; privilege escalation is enabled only there so those helpers can run. The Forgejo Runner container remains non-root, drops all capabilities, and disallows privilege escalation. The pod has no Kubernetes service-account token, and its network access remains constrained by Cilium.

The Podman sidecar reads the existing registry pull Secret from a read-only mount, then copies its Docker config into a memory-backed `emptyDir` for Podman's writable auth file. This keeps the registry credential out of rendered Helm output and limits the writable copy to the Pod lifetime.

The Podman service uses the `vfs` storage driver because its rootless `overlay` store failed during image pulls in the Kubernetes pod. `vfs` avoids nested overlay mounts at the cost of additional ephemeral disk use and slower image operations. Its container root filesystem is writable so Podman can stage pull data under `/var/tmp`; the Forgejo Runner container remains read-only.

### Build and execute a migration bundle before image publication

The trusted release workflow builds a migration bundle from immutable source revision `R` and transfers it as a Forgejo Actions artifact to the release job. That job executes the bundle using the generated database connection, with workflow-level serialization and an application-controlled PostgreSQL migration lock. It then builds and publishes the Web and Worker images from the same revision `R` only after a successful migration.

The migration bundle, images, and release metadata must identify the same source revision. It must return a nonzero status on failure, avoid printing database credentials, and be safe to rerun after an interrupted job. A successful migration followed by image-build or registry failure is not rolled back automatically; the old workload continues on the compatible expanded schema and the same release may be retried.

Publishing candidate images before migration was rejected because Image Updater can observe and deploy them before the schema gate completes. Moving the migration into application startup was rejected because concurrent Web and Worker starts make migration ownership, retry, and failure behavior ambiguous.

### Leave GitOps promotion to Image Updater

The Actions workflow publishes final immutable images to Forgejo but never writes `home-ops`. Extend the existing Image Updater configuration to discover the Raid Replay Web and Worker releases through a dedicated read-only registry identity, write their digest references through its established Git write-back path, and let Argo CD reconcile the commit.

The release images use one shared release identifier and are published only after migration success. Web and Worker still must tolerate short version skew because Image Updater and Argo CD reconcile their distinct image references independently.

Giving the Actions workflow the shared Argo CD deploy key or an Argo API token was rejected because it would bypass the repository's GitOps source of truth and conflate release work with cluster administration.

### Use expand/deploy/contract migrations

The existing released Raid Replay chart remains the declarative owner of its CloudNativePG database, whose generated Service and application Secret are available to the release runner. Every automated pre-publication migration must be additive or otherwise compatible with the currently running Web and Worker versions. After Image Updater promotes the new images and Argo CD reports a healthy rollout, a later release may remove obsolete schema only after all supported old versions have stopped using it. A rollback across a completed destructive cleanup is intentionally unsupported; restore requires a schema-compatible application version or an operator-led recovery decision.

Splitting the database into a separate Argo CD application was rejected by the user. It would simplify bootstrap ordering but adds a second application lifecycle for an intentionally single application database.

## Risks / Trade-offs

- [A trusted workflow or runner registration credential is compromised] -> Keep the runner repository-scoped, register it with an operator-managed secret, rotate the registration credential when no longer needed, and avoid reusing Argo, Kubernetes, or registry-pull identities.
- [The selected rootless runner executor cannot build the required images or transfer artifacts] -> Validate the exact Forgejo and runner versions with the migration artifact and image-build workflow before enabling the production runner; do not weaken the design by adding a host socket or privileged executor without a separate security decision.
- [A migration succeeds but publication or reconciliation fails] -> Require expand-compatible migrations, preserve the existing running version, retry the same source revision, and inspect Image Updater and Argo CD before attempting a different release.
- [Web and Worker briefly use different release versions] -> Use shared release identifiers and require cross-version compatibility for the deployment window.
- [The archived Raid Replay deployment requirement still names an operator migration] -> This change modifies that durable requirement to make the migration-gated workflow the release prerequisite.

## Migration Plan

1. Enable Forgejo Actions and validate a disposable repository-scoped runner can register, receive an artifact, and report its result without exposing credentials.
2. Deploy and validate the runner's namespace-local Secret reference and Cilium policy. Confirm it can reach only PostgreSQL, DNS, and Forgejo/registry endpoints and has no Kubernetes, Argo CD, or Git write authority.
3. Operator: configure the separate private Raid Replay repository's protected release workflow, migration bundle, concurrency, and registry publisher identity. Verify a non-production or disposable migration fails closed without publishing images.
4. Operator: create the Image Updater registry-read identity in the `argocd` namespace, configure Raid Replay image discovery, and verify that an eligible published release produces Image Updater Git write-back and an Argo CD rollout.
5. For rollback before a destructive schema cleanup, keep the expanded schema and let Image Updater select a prior schema-compatible image. After destructive cleanup, do not roll back to versions that use removed schema; halt release automation and use an operator-led recovery procedure instead.
