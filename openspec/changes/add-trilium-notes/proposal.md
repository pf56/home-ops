## Why

The homelab lacks a self-hosted personal knowledge base for notes, attachments, and web clippings. TriliumNext provides this capability and can use the cluster's existing GitOps, persistent-storage, internal-routing, and backup patterns.

## What Changes

- Add a GitOps-managed TriliumNext server application to the home Kubernetes cluster.
- Persist Trilium's SQLite database, attachments, revisions, and built-in backups on a 20 Gi Longhorn volume.
- Expose the service only through the internal HTTPS domain `trilium.internal.paulfriedrich.me`.
- Use Trilium's native authentication rather than an external identity provider or public edge authentication.
- Back up the persistent data directory daily through the established VolSync/restic workflow.

## Capabilities

### New Capabilities
- `trilium-notes`: Provide an internal, persistent, and recoverable TriliumNext knowledge-base service.

### Modified Capabilities

- None.

## Impact

- Adds a local Helm chart under `kubernetes/apps/`, automatically deployed by the existing Argo CD ApplicationSet.
- Uses the TriliumNext container image, Longhorn storage, Cilium Gateway API routing, VolSync, restic, and Infisical-managed backup credentials.
- Adds `trilium.internal.paulfriedrich.me` to the Nix-managed internal DNS zone consumed by the router's nameserver role.
