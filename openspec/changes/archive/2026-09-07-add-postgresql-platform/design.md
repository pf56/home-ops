## Context

The cluster uses Argo CD ApplicationSets to discover infrastructure and application Helm charts, Longhorn for persistent volumes, Infisical for externally managed secrets, and Grafana Alloy's Kubernetes monitoring stack. There is no PostgreSQL operator, shared application chart location, or S3-compatible backup target today. See proposal.md for motivation and `specs/postgresql-platform/spec.md` for the behavior contract.

## Goals / Non-Goals

**Goals:**

- Establish one GitOps-managed PostgreSQL control plane for all future application databases.
- Give each application an isolated, single-instance cluster using a small, consistent Helm values interface.
- Keep PostgreSQL image selection centrally controlled while permitting an application to choose an approved major version.
- Use the existing Longhorn storage class and generated Kubernetes Secrets without adding plaintext credentials to Git.

**Non-Goals:**

- Migrating existing application data or adopting a database in this change.
- PostgreSQL high availability, replicas, pooling, read-only routing, or cross-application database sharing.
- Off-cluster backup, point-in-time recovery, WAL archiving, or claiming a restore guarantee.
- A graphical database portal or a general-purpose database user-management service.

## Decisions

### Use CloudNativePG as the controller

Deploy CloudNativePG as a Helm dependency in a new `kubernetes/infrastructure/cloudnative-pg` application, with the normal Argo CD `config.json` metadata. It provides a PostgreSQL-native custom resource and generated application credentials while keeping database instances scoped to ordinary Kubernetes namespaces.

CloudNativePG is preferred over a shared manually managed PostgreSQL server because applications can use separate server versions, storage allocations, and lifecycles. Crunchy PGO and Zalando Postgres Operator are viable alternatives, but add a larger platform surface for the initial single-instance use case.

The controller application must be healthy before an application containing a CloudNativePG resource is first synced. Existing ApplicationSets do not encode cross-application ordering, so this is an explicit operational prerequisite documented with the shared chart.

### Create a constrained shared Helm chart

Add a local reusable chart under `kubernetes/charts/postgresql`. Application charts consume it with a `file://` Helm dependency. This introduces an intentional shared-chart location, so `AGENTS.md` must document it as a source-of-truth boundary.

The chart renders the CloudNativePG resource and hides controller-specific details. Its values interface exposes only:

- An approved PostgreSQL major version.
- A persistent storage size.
- An optional database name, defaulting deterministically from the release.
- Optional standard Kubernetes resource requests and limits.

It does not expose replica count, backup configuration, arbitrary PostgreSQL images, or arbitrary controller passthrough values. A `values.schema.json` and template validation enforce required storage and an allowlist of supported versions. The version-to-image mapping is maintained in the shared chart using pinned image references.

### Use a consistent per-application cluster convention

The shared chart creates one `Cluster` resource with a deterministic name based on the parent Helm release and a `-postgresql` suffix. The resource is created in the application namespace and requests `instances: 1` with a Longhorn PVC.

CloudNativePG creates the application credential Secret and read/write Service for that cluster. The shared chart documents their deterministic names and keys so a consuming application can reference them without committing any credential value. Credentials are operator-generated rather than sourced from Infisical because no pre-existing application secret is required.

### Defer backup and high availability deliberately

The initial cluster declaration contains no backup or WAL archive configuration and never creates more than one PostgreSQL instance. Longhorn's replicated persistent volume is the only durability mechanism in scope.

Existing VolSync snapshot replication is not used for PostgreSQL because it is not a PostgreSQL-aware off-cluster recovery mechanism. When an S3-compatible target exists, a follow-up change should add controller-native base backups and WAL archiving; local CSI snapshots can be evaluated separately as convenience recovery rather than disaster recovery.

### Preserve the existing observability model

The controller and database pods must retain standard Kubernetes logs and expose the operator-supported Prometheus metrics endpoint. The implementation verifies that the existing Alloy annotation autodiscovery mechanism can scrape the database metrics without introducing a second monitoring stack. The shared chart adds only the metadata required by that existing mechanism.

## Risks / Trade-offs

- [No scheduled backup or restore guarantee] -> The proposal explicitly limits the initial platform to non-critical data; add object storage and test recovery before relying on it for important workloads.
- [A single instance is unavailable during a PostgreSQL pod or node outage] -> Keep the one-instance profile explicit and introduce a separately tested HA profile only when a workload requires it.
- [CloudNativePG CRDs must exist before consumer applications sync] -> Deploy and verify the infrastructure application before adding the first consuming application; document this prerequisite in the shared chart.
- [Pinned PostgreSQL images require maintenance] -> Centralize the mapping in one chart and update it through normal dependency/image maintenance rather than allowing app-specific image overrides.
- [A local Helm dependency can become stale in a consumer chart] -> Regenerate dependency locks and validate rendering whenever an application adopts or updates the shared chart.
- [Metrics discovery may not match generated pod metadata by default] -> Validate scraping against the existing Alloy configuration before declaring the platform complete.

## Migration Plan

1. Add and sync the CloudNativePG infrastructure application, then verify that its controller deployment is healthy and database CRDs are established.
2. Add the reusable chart and render it locally with representative supported version and storage values; no persistent sample database is required at this stage.
3. Before the first production consumer, create a disposable smoke database in an isolated namespace to verify reconciliation, generated credentials, Longhorn provisioning, connectivity, and metric collection. Remove the smoke database after verification.
4. Adopt the shared chart in the incoming application only after the controller and smoke test are successful.

Rollback the shared chart adoption by removing the consumer's database declaration only after its data is no longer needed. Do not uninstall the CloudNativePG controller or delete its CRDs while any managed database exists; first migrate or remove all consumers, then remove the controller application if required.
