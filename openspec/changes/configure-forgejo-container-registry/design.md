## Context

See [proposal.md](proposal.md) for motivation. The existing Forgejo service runs natively on a 32 GiB NixOS VM with SQLite, local persistent storage, hourly Forgejo dumps, and Restic backup of the dumps. Nginx terminates TLS for `git.internal.paulfriedrich.me` and proxies every path to Forgejo on localhost, but does not set an upload body-size limit. Forgejo packages currently use upstream defaults: enabled, local storage, and no quota. The NixOS Forgejo module schedules its dump command but does not expose Forgejo's package-data skip flag.

## Goals / Non-Goals

**Goals:**

- Make the existing Forgejo endpoint a deliberate private OCI registry suitable for internal Kubernetes workloads.
- Bound registry growth so image storage and dump creation retain capacity on the 32 GiB VM disk.
- Preserve the existing single-service backup model while deliberately omitting rebuildable registry blobs.

**Non-Goals:**

- A separate registry hostname, port, VM, or S3-compatible storage service.
- Forgejo Actions, runners, automatic image builds, image retention policies, or automated package deletion.
- Storing Forgejo access tokens or Kubernetes registry credentials in this repository.

## Decisions

### Reuse the Forgejo HTTPS origin and root proxy route

OCI clients will use `git.internal.paulfriedrich.me/<owner>/<image>:<tag>` over the existing HTTPS endpoint. Forgejo's registry API is always rooted at `/v2`; the existing root proxy forwards that path, so a separate location is unnecessary. Set Nginx's `clientMaxBodySize` to 512 MiB on the Forgejo virtual host, matching Forgejo's recommended reverse-proxy limit and allowing normal image layers rather than Nginx's small default request limit.

A registry-specific hostname or location was rejected because it would require additional DNS, certificate, firewall, and routing state without isolating the storage or authentication service.

### Make packages and their quota explicit

Set Forgejo packages enabled and rely on Forgejo's default repository units, which include `repo.packages` for new repositories. Enable Forgejo soft quota and set the default owner total to 12 GiB. This reserves approximately half of the 32 GiB VM disk for the operating system, Nix store, repositories, temporary upload data, and a locally generated dump while retaining a useful registry capacity for the small internal deployment scope.

The quota governs all Forgejo-managed data for an owner, not only container blobs. This is intentional: repository, package, and attachment growth share the same finite VM disk. Package-specific limits and an unlimited registry were rejected because they leave another owner-controlled data class able to exhaust the disk. Forgejo quotas are soft, so a started upload can exceed its threshold; quota is a guardrail rather than absolute disk reservation.

### Keep local storage but omit package payloads from dumps

Retain local Forgejo package storage. It shares the service's lifecycle and avoids introducing an object store solely for a small internal registry. Override the NixOS module's generated `forgejo-dump` service command to pass Forgejo's supported `--skip-package-data` flag while retaining the module-owned dump timer, archive format, cleanup policy, and Restic backup path.

The Forgejo database remains in the dump and can retain package metadata, but package blobs are intentionally absent after restore. Recovery therefore restores Git repositories and Forgejo service state, then repopulates required images from their build sources. A disposable private image will verify that a generated dump excludes payload data and that a restored non-production service can accept and serve a newly republished image.

Moving package storage to MinIO or another S3-compatible service was rejected because it adds credentials, backup responsibilities, and an availability dependency. Backing up package blobs was rejected because the images are rebuildable and would dominate the service backup volume.

### Keep credentials operator-managed and least-privilege

Publishers will use Forgejo personal access tokens with `write:package`; pull-only clients use `read:package`. Kubernetes private-image pulls use an operator-created image-pull credential scoped to the registry identity. No token or generated Docker config is committed to Nix, Helm, or OpenTofu state.

Using an administrative or broad API token was rejected because registry pushes do not require repository administration. Public registry access was rejected because the Forgejo service and its hosted repositories are internal and private by design.

## Risks / Trade-offs

- **[A soft quota can be exceeded by an upload already in progress]** -> Maintain substantial disk headroom and use 12 GiB, not the full free capacity, as the default owner limit.
- **[A single layer exceeds 512 MiB]** -> Require image producers to keep layers within the proxy limit or explicitly revise the limit and capacity calculation before deployment.
- **[A restored service retains package metadata without the corresponding blobs]** -> Treat images as ephemeral, test republishing after recovery, and document rebuilding required images from their source repositories.
- **[A required historical image cannot be rebuilt promptly]** -> Keep immutable build inputs and image definitions in Git; do not rely on the registry as the sole image archive.
- **[Leaked registry credentials permit package access]** -> Use minimally scoped, separately managed tokens and revoke/replace them through Forgejo if compromise is suspected.
- **[Disabling the registry disrupts running image pulls]** -> Do not roll back registry availability until affected workloads have been retagged to an alternative source; registry data remains on disk unless deliberately removed.

## Migration Plan

1. Apply the declarative Forgejo and Nginx settings after the existing Forgejo GitOps migration configuration is deployed.
2. Create a dedicated publisher token with `write:package` and a pull-only token with `read:package`; create the corresponding Kubernetes image-pull credential outside this repository.
3. Authenticate to the internal Forgejo host, push and pull a disposable private image containing a layer larger than the previous default Nginx limit and no larger than 512 MiB, and verify anonymous access is denied.
4. Generate a current Forgejo dump and verify it excludes package payload data. Restore it into a non-production recovery environment, republish the disposable image, and pull the new image from the restored service.
5. If validation fails, revoke the created tokens and remove the Kubernetes image-pull credential. Do not delete registry data during rollback; preserve it for diagnosis and rebuild the image from its source when required.
