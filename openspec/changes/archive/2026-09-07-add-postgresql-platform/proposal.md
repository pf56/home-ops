## Why

Applications need a consistent, declarative way to provision their own PostgreSQL databases without each application independently operating a database server. The upcoming service needs this platform capability, while retaining the ability for different applications to select supported PostgreSQL major versions.

## What Changes

- Deploy CloudNativePG as a GitOps-managed Kubernetes infrastructure component.
- Add a shared Helm chart that application charts use to declare an isolated, single-instance PostgreSQL cluster through a constrained platform interface.
- Standardize Longhorn-backed storage, approved PostgreSQL major-version selection, generated application credentials, and connection discovery for managed clusters.
- Exclude high-availability configurations and scheduled backups from the initial platform; database backups will be designed once object storage is available.
- Add validation for the operator chart and shared application-facing chart.

## Capabilities

### New Capabilities
- `postgresql-platform`: Provides applications with a consistent declarative interface for single-instance, isolated PostgreSQL clusters managed by CloudNativePG.

### Modified Capabilities

- None.

## Impact

- Adds a CloudNativePG Helm dependency and its Kubernetes custom resource definitions to cluster infrastructure.
- Adds a reusable local Helm chart and makes application database configuration part of the GitOps source of truth.
- Uses the existing `longhorn` storage class and Argo CD ApplicationSet discovery conventions.
- Does not add backup credentials, object storage, scheduled backups, or high-availability database deployments.
