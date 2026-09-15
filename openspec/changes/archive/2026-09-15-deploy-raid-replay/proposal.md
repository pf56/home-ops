## Why

Raid Replay has immutable Web and Worker images in the internal Forgejo registry but no production deployment, private media store, or isolated database in the home Kubernetes cluster. It needs a public, OAuth-safe HTTPS origin and narrowly scoped connectivity without introducing plaintext credentials or broad Internet access.

## What Changes

- Provision a Bunny Storage S3-compatible zone in Frankfurt from a new `infrastructure/raid-replay` OpenTofu root. Bunny Storage's preview API provides wildcard CORS and automatically expires incomplete multipart sessions after ten days.
- Add a GitOps-managed `raid-replay` Helm application with immutable Forgejo image digests, separate Web and Worker workloads, a CloudNativePG database, and a shared Data Protection key ring.
- Synchronize application and S3 credentials from Infisical and reference an operator-managed Forgejo registry-pull credential without committing credential material.
- Restrict Web and Worker traffic with Cilium policies and allow Newt to reach only the Raid Replay Web Service.
- Expose the Web Service through the existing Pangolin and Newt path at `https://raid-dev.0x10d.tech`.
- Document explicit pre-deployment database migration and external deployment prerequisites.

## Capabilities

### New Capabilities
- `raid-replay-deployment`: GitOps deployment, persistent application dependencies, secure public exposure, and operational release prerequisites for Raid Replay.
- `raid-replay-object-storage`: OpenTofu-managed Bunny Storage S3-compatible configuration for Raid Replay media.
- `raid-replay-network-security`: Least-privilege Cilium connectivity for Raid Replay workloads and the Newt tunnel.

### Modified Capabilities
- None.

## Impact

- New `infrastructure/raid-replay` OpenTofu configuration using Bunny Storage and Infisical.
- New `kubernetes/apps/raid-replay` Helm chart and a targeted update to the Newt Cilium policy.
- Existing CloudNativePG, Longhorn, Infisical, Cilium, Newt, Pangolin, and Forgejo registry integrations.
- The Raid Replay source repository must add trusted forwarded-header handling before public deployment so proxied HTTPS requests produce correct redirects, secure cookies, and OAuth callback URLs.
- An operator must create or configure the Pangolin resource, run each required database migration before syncing a schema-changing release, and manage the non-repository credentials.
