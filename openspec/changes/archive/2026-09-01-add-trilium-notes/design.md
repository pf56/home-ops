## Context

The cluster deploys application-local Helm charts through the Argo CD ApplicationSet. Stateful apps such as Vaultwarden use a single-replica StatefulSet, a Longhorn `ReadWriteOnce` volume, a Cilium Gateway `HTTPRoute`, and a VolSync `ReplicationSource` that snapshots the volume for restic backups. See proposal.md and `specs/trilium-notes/spec.md` for motivation and required behavior.

TriliumNext stores its SQLite database, attachments, revisions, configuration, and its built-in backups in one data directory. SQLite permits only one writer, so the application cannot safely be scaled horizontally or share its data volume across pods.

## Goals / Non-Goals

**Goals:**
- Deploy one TriliumNext server with persistent data and health probes.
- Restrict the application to the internal HTTPS hostname.
- Reuse Longhorn, Cilium Gateway API, VolSync, restic, and Infisical patterns already used by applications in this repository.
- Preserve TriliumNext's local credentials and built-in backup behavior.

**Non-Goals:**
- Public note sharing, external ingress, OAuth2 Proxy, OIDC, or SSO.
- High availability, multiple writable replicas, or multi-cluster synchronization.
- Prometheus metrics collection, which would require managing an ETAPI token.
- Migration from an existing TriliumNext installation.

## Decisions

### Application-local chart

Create `kubernetes/apps/trilium/` as a local Helm chart with `config.json`. The existing ApplicationSet discovers this directory and creates the target namespace and Argo CD application.

This follows every existing application chart and keeps the deployment manifests, the pinned image version, and the backup configuration in the repository. Using the official upstream Helm chart was considered, but it introduces the bjw-s common chart dependency and does not match this repository's self-contained chart convention.

### Version-pinned official TriliumNext image

Use the official multi-architecture `triliumnext/trilium:v0.105.0` image. It starts as root to set the data directory ownership, then runs Trilium as UID/GID `1000`; mount the data volume at `/home/node/trilium-data` and run the backup mover as UID/GID `1000`.

The upstream rootless Dockerfile uses UID/GID `1001`, but upstream does not publish a versioned rootless image for the current stable release. Its documented `triliumnext/notes:rootless` reference is not part of the production release workflow and cannot meet the pinned-release requirement. Using the supported root-startup image avoids maintaining a custom image while remaining compatible with the namespace's baseline pod-security policy.

### Single StatefulSet with Longhorn storage

Use a one-replica StatefulSet and a 20 Gi Longhorn `ReadWriteOnce` volume claim template. Mount the entire Trilium data directory rather than individual database files so attachments, WAL files, revisions, configuration, and internal backups remain coherent.

A Deployment and shared or `ReadWriteMany` storage were considered and rejected because they make it too easy to run concurrent SQLite writers. Twenty Gi is the agreed initial capacity and can be expanded later using Longhorn's supported volume expansion workflow.

### Internal DNS and routing through Cilium Gateway

Add a `trilium` CNAME to `cilium-gateway` in `nix/modules/services/nameserver/internal.paulfriedrich.me.zone`. The router includes the nameserver role and serves this Nix-managed zone, so the DNS record must be declared there alongside the existing Cilium-routed application records.

Expose only an HTTPS `HTTPRoute` for `trilium.internal.paulfriedrich.me` through the `cilium-gateway` in the `cilium` namespace. Configure TriliumNext to trust the cluster pod CIDR `10.244.0.0/16`, from which Cilium Gateway proxy traffic originates, so login and rate-limiting behavior use the forwarded client address.

Older applications use Traefik Ingress resources, but newer Vaultwarden configuration uses the Cilium Gateway route pattern and is the current repository precedent. No HTTPRoute or Service type will expose the application publicly.

### Native Trilium authentication

Do not configure an identity provider, OAuth2 Proxy middleware, or no-authentication mode. The first user will complete Trilium's native setup and manage local credentials and optional TOTP in the application.

This minimizes secret handling and matches the internal-only requirement. SSO is deferred and would require a separate design because configuring OIDC replaces Trilium's password login.

### Snapshot-based off-cluster backups

Add a daily VolSync `ReplicationSource` for the StatefulSet PVC using Longhorn snapshots and the repository's existing restic retention: seven daily, four weekly, twelve monthly, and one yearly recovery points. Add the matching Infisical resources that materialize the restic configuration secret in the `trilium` namespace.

The backup mover will use Trilium's UID/GID `1000` and `fsGroup` to retain read access to the data. Trilium's built-in daily, weekly, monthly, and pre-upgrade backups remain enabled as an additional local recovery layer; they do not replace the restic copy.

## Risks / Trade-offs

- [The official image requires root during startup] -> Use the supported, version-pinned image in a baseline pod-security namespace; it drops to UID/GID `1000` before starting Trilium.
- [A Longhorn snapshot captures unexpected SQLite state] -> Back up the complete data directory and test a restore into an isolated PVC before relying on the backup policy for recovery.
- [The application becomes unavailable while its sole pod or volume is unavailable] -> This is an accepted SQLite single-writer trade-off; retain off-cluster restic backups and use Longhorn recovery procedures.
- [Volume growth from attachments and revisions exceeds 20 Gi] -> Monitor PVC use and expand the Longhorn volume before capacity exhaustion.
- [Trilium initial setup is not performed] -> Treat native account initialization and optional TOTP enrollment as an explicit post-deployment operator action.

## Migration Plan

1. Add the Nix-managed DNS record, chart, routing, storage, and backup resources to Git.
2. Create the Infisical project and restic credentials outside the repository, then provide the namespace-local Infisical universal-auth credentials using the existing secure workflow.
3. Apply the router Nix configuration so internal DNS serves the Trilium hostname.
4. Merge the GitOps change and wait for Argo CD to create the namespace, application resources, PVC, and pod.
5. Confirm the pod passes its health checks and the internal HTTPS hostname reaches the native Trilium setup screen.
6. Complete native account setup and, if desired, enroll TOTP.
7. Confirm the first VolSync backup completes, then perform a documented restore test into an isolated namespace or PVC.

Rollback consists of reverting the Git change to remove routing and workload resources while retaining the StatefulSet PVC and off-cluster backups. Do not delete the PVC or restic repository as part of routine rollback.
