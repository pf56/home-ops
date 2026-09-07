# PostgreSQL

This chart creates exactly one CloudNativePG `Cluster` for the parent Helm
release. The CloudNativePG infrastructure Application must be healthy before a
consumer application containing this chart is first synced.

## Consumer dependency

Declare the local dependency in an application chart and build dependencies
before rendering or committing its lock file:

```yaml
# Chart.yaml
dependencies:
  - name: postgresql
    version: 1.0.0
    repository: file://../../charts/postgresql
```

```yaml
# values.yaml
postgresql:
  version: "17"
  storage:
    size: 10Gi
  database: app
  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      memory: 512Mi
```

Run `helm dependency build` in the consuming chart, then render it with
`helm template <release> .`. The dependency produces a cluster named
`<release>-postgresql`, a read/write Service named `<release>-postgresql-rw`,
and an operator-generated application Secret named `<release>-postgresql-app`.
The Secret contains the generated connection data, including `username`,
`password`, `dbname`, `host`, `port`, and `uri`; no credential values belong in
Git.

## Interface

`postgresql.version` accepts only `16` and `17`. The chart centrally pins their
CloudNativePG image references. `postgresql.storage.size` is provisioned from
the `longhorn` storage class. `postgresql.database` defaults to the Helm release
name. `postgresql.resources` optionally configures Kubernetes requests and
limits.

The chart deliberately does not expose replicas, backup schedules, WAL
archiving, remote backup storage, VolSync replication, arbitrary images, or
controller passthrough values. Database pod metrics use the existing Alloy
`k8s.grafana.com` annotation autodiscovery convention on port `9187`.
