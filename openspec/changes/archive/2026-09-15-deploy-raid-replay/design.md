## Context

See proposal.md for motivation. Raid Replay provides separate .NET Web and Worker images through the internal Forgejo registry. Both use PostgreSQL and private S3-compatible object storage, and share ASP.NET Core Data Protection keys to decrypt tenant Warcraft Logs connections. The cluster already supplies CloudNativePG, Longhorn, Infisical, Cilium, Newt, and a local PostgreSQL consumer chart. Pangolin is externally hosted and its resource configuration is not represented in this repository.

## Goals / Non-Goals

**Goals:**

- Create a reproducible, digest-pinned GitOps deployment at `https://raid-dev.0x10d.tech`.
- Provision a private Bunny Storage S3-compatible zone with the direct browser upload behavior required by Raid Replay.
- Enforce separate least-privilege network policies for Web, Worker, and Newt.
- Keep credentials outside Git and make release prerequisites explicit.

**Non-Goals:**

- Automatic database migration, database backup, WAL archiving, point-in-time recovery, or object-storage backup.
- A public Cilium Gateway route, internal DNS record, second Newt tunnel, or Pangolin server changes.
- Automatic image builds, tag discovery, or a registry credential-management system.
- Source-code changes in the separate Raid Replay repository.

## Decisions

### Use a dedicated OpenTofu root for Object Storage

Create `infrastructure/raid-replay` beside the existing home and remote roots. It uses the existing Infisical pattern to retrieve the Bunny account API key as an ephemeral provider input and creates one `type = "S3"` Bunny Storage zone in Frankfurt. S3 compatibility can only be selected when the zone is created, so changing it requires replacement. The zone is protected from accidental destruction after creation.

The S3 endpoint is `https://de-s3.storage.bunnycdn.com`; the application uses path-style S3 requests, so no bucket-specific DNS name is required. Bunny uses the storage-zone name as the S3 access-key ID and the zone password as the S3 secret. The operator stores those application credentials in Infisical after creation; the Bunny API key remains distinct and is used only to manage the zone.

Bunny's S3 preview does not support ACL, lifecycle, or configurable CORS APIs. Credentialed S3 access keeps media private, but the endpoint always returns `Access-Control-Allow-Origin: *`. This is accepted for the private presigned-URL upload design. Bunny expires incomplete multipart sessions after ten days; no completed-object expiration or transition is configured.

Use of Longhorn, a Storage Box, or public buckets is rejected because the application requires private S3 multipart presigning directly from browsers. Backups remain deliberately out of scope despite the new S3 target.

### Model Raid Replay as a standalone Helm application

Create `kubernetes/apps/raid-replay` using the repository's local-chart and ApplicationSet discovery conventions. It declares the shared `postgresql` dependency for an isolated PostgreSQL 17 instance and consumes its generated application connection Secret as `ConnectionStrings__raidreplay`.

The Web Deployment serves port 8080 through a ClusterIP Service. The Worker has no Service. Both use the approved immutable images:

- `git.internal.paulfriedrich.me/pfriedrich/raid-replay-web@sha256:77d51b1ed10fdfe14dcd4445aefcd8384b77e8d8ba4531db222bb29835406e27`
- `git.internal.paulfriedrich.me/pfriedrich/raid-replay-worker@sha256:372b7e67e859f6741108f0c7757f37bd48ed826fff06788ad9015280c87acac2`

Mutable `latest` references are rejected because their node-cache behavior cannot identify the deployed release. A direct CloudNativePG manifest is rejected to preserve the shared constrained database interface.

### Persist one shared Data Protection key ring

Create one small Longhorn `ReadWriteMany` PVC and mount it at `/home/app/.aspnet/DataProtection-Keys` in both deployments. Each pod runs with a compatible filesystem group so the non-root application user can write keys. This follows the established Longhorn RWX usage in Copyparty and keeps the key ring available across Web and Worker restarts.

Separate per-pod volumes and `emptyDir` are rejected because they make encrypted tenant Warcraft Logs connections unreadable from the other workload or after restart. A Kubernetes Secret is rejected because Data Protection needs a writable, rotating key ring.

### Divide secret ownership by lifecycle

Application settings, Battle.net credentials, Warcraft Logs credentials, and Bunny S3 credentials are synchronized from an application-specific Infisical project/path. The chart references but does not create the Forgejo Docker pull Secret, following the existing registry change's operator-managed `read:package` credential decision.

This avoids plaintext configuration in Git and avoids placing a long-lived Forgejo Docker configuration in the OpenTofu state. The operator creates or refreshes the image-pull Secret separately before the first application sync.

### Expose only through Pangolin and Newt

The Web Service is the sole Newt backend for this application. Add the Service and HTTP port to the Newt Cilium policy, then configure a Pangolin resource for `raid-dev.0x10d.tech`. The existing DNS configuration already covers `0x10d.tech`; no internal `HTTPRoute` is used because Cilium Gateway accepts only `*.internal.paulfriedrich.me`.

The Newt backend policy permits only the Web Service. The Raid Replay Web policy reciprocally permits ingress only from Newt. The Worker permits no application ingress.

### Allow only workload-specific external dependencies

Both application policies allow DNS and the PostgreSQL read/write Service. Web additionally permits HTTPS to `de-s3.storage.bunnycdn.com`, `www.warcraftlogs.com`, `oauth.battle.net`, and `eu.api.blizzard.com`. Worker permits HTTPS only to Bunny Storage and `www.warcraftlogs.com` outside the cluster.

An application-wide rule allowing only Warcraft Logs is rejected: Web must complete Battle.net login and both workloads need S3 access. Broad `0.0.0.0/0` or wildcard FQDN allowances are rejected as they defeat the requested egress boundary.

### Keep migrations operator-controlled and require proxy-header support

The currently published runtime images do not provide a migration command and do not automatically migrate on startup. The release procedure therefore explicitly requires the operator to run and verify the application migration before syncing any release that needs it.

The current Web source must also add trusted forwarded-header processing before Pangolin exposure. TLS terminates before Newt, while the application constructs OAuth callback URLs from the inbound scheme and host and enables HTTPS redirection. The Helm chart cannot safely solve this source-level trust boundary. Deployment remains blocked until an upstream release is available and its callbacks resolve to `https://raid-dev.0x10d.tech`.

## Risks / Trade-offs

- [Bunny S3 preview changes or lacks a required S3 operation] → Confirm the Bunny provider schema and S3 compatibility matrix during implementation. Keep the application dependent only on documented object and multipart operations.
- [Bunny wildcard CORS is broader than the application can accept] → Do not expose direct browser uploads until a pull-zone CORS policy or another compatible storage provider is selected.
- [Bunny does not expose multipart `ETag` response headers to browsers] → Verify browser access to `ETag` with a staging multipart upload before public deployment. Block direct browser multipart uploads if the header is unavailable.
- [The image-pull Secret is absent or has insufficient Forgejo scope] → Require creation of a dedicated `read:package` pull credential and verify a private image pull before syncing the workloads.
- [Forwarded headers are untrusted or unavailable] → Do not enable the Pangolin resource until the upstream source release has a narrowly trusted proxy configuration and OAuth callback verification succeeds.
- [A migration fails after an incompatible release is synced] → Run and verify migrations before sync; roll back workloads only to a release compatible with the resulting schema.
- [A single PostgreSQL instance or Longhorn volume fails] → This is an accepted availability and recovery limitation; backups and HA are explicitly out of scope.
- [A Newt policy selector does not match the deployed tunnel or application labels] → Render the policy and verify the intended identities with Cilium policy status before enabling public traffic.

## Migration Plan

1. Place the Bunny account API key in Infisical, then apply `infrastructure/raid-replay` to create the S3-compatible Frankfurt storage zone. Store the resulting zone name and password as the application S3 access key and secret in Infisical without printing either value. Verify credentialed path-style access to `de-s3.storage.bunnycdn.com` and wildcard CORS behavior.
2. Create the operator-managed Kubernetes Forgejo image-pull Secret with a dedicated `read:package` credential. Do not commit its Docker configuration.
3. Confirm the upstream Raid Replay release has trusted forwarded-header support. Configure the Pangolin resource for `raid-dev.0x10d.tech` only after its tunnel backend and public HTTPS behavior are validated.
4. Run and verify the database migration using the operator procedure before the first sync and before every schema-changing release.
5. Sync the Helm application after CloudNativePG is healthy. Verify the generated database, both workload readiness states, shared key-ring mount permissions, private image pulls, and Cilium policy enforcement.
6. Verify a Battle.net login, Warcraft Logs connection callback, public report import, and browser multipart upload/playback from the public origin.

To roll back a workload release, retain the bucket, database, and shared key ring, then sync a prior image digest that is compatible with the already-migrated schema. Disable the Pangolin resource to stop public traffic if proxy validation fails. Do not destroy persistent data as part of an application rollback.
