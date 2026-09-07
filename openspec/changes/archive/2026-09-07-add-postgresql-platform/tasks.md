## 1. PostgreSQL Controller Infrastructure

- [x] 1.1 Add the CloudNativePG infrastructure Helm chart, pin its dependency version, and add ApplicationSet discovery metadata; verify `helm dependency build` and `helm template --include-crds` succeed for the chart.
- [x] 1.2 Configure the controller to expose its standard metrics and operate with the existing cluster security and monitoring conventions; verify the rendered resources contain the intended namespace, labels, and metric configuration.
- [x] 1.3 Update `AGENTS.md` to document `kubernetes/charts/` as the source-of-truth location for reusable local Helm charts; verify the repository guidance accurately describes the new layout.

## 2. Reusable Application Database Chart

- [x] 2.1 Create the `kubernetes/charts/postgresql` Helm chart with chart metadata, defaults, schema validation, helpers, and documentation; verify `helm lint` succeeds.
- [x] 2.2 Implement the constrained database interface with required Longhorn storage, optional database name and resource settings, and a deterministic cluster name; verify a representative render creates exactly one CloudNativePG cluster with `instances: 1` and `storageClass: longhorn`.
- [x] 2.3 Add a centrally maintained, pinned image mapping for approved PostgreSQL major versions and reject unsupported versions; verify a supported-version render succeeds and an unsupported-version render fails with an actionable error.
- [x] 2.4 Configure operator-generated application credentials, the read/write connection endpoint convention, and metrics autodiscovery metadata without committing credential values; verify rendered resources document or expose the expected generated Secret and service names and contain no backup, WAL archive, replication, or multi-instance configuration.
- [x] 2.5 Document application consumption through a `file://` Helm dependency, including the prerequisite that the CloudNativePG Application is healthy before first use; verify the documented example renders successfully against the local chart.

## 3. Validation And Operator Handoff

- [x] 3.1 Regenerate required Helm dependency locks and validate every new or changed chart with `helm dependency build`, `helm lint`, and `helm template`; verify all commands complete successfully without plaintext credentials in output.
- [x] 3.2 Validate the change artifacts with `openspec validate add-postgresql-platform --strict`; verify it exits successfully.
- [x] 3.3 After an operator syncs the CloudNativePG infrastructure application, create a disposable database in an isolated namespace and verify controller readiness, Longhorn provisioning, generated-credential connectivity, and metrics discovery; document the result before adopting the chart in the first application. This requires Kubernetes access and MUST be performed without printing credential values.

### Smoke Test Result (2026-09-07)

- CloudNativePG reconciled `postgresql-smoke-postgresql` in the isolated `postgresql-smoke` namespace.
- The generated PVC `postgresql-smoke-postgresql-1` bound a 1Gi Longhorn volume.
- A temporary client connected with the operator-generated application Secret and returned `SELECT 1` without printing credential values.
- Prometheus returned `up{namespace="postgresql-smoke"} == 1`, confirming Alloy annotation autodiscovery.
