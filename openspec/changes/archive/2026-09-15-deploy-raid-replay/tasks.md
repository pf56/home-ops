## 1. Object Storage Infrastructure

- [x] 1.1 Create the `infrastructure/raid-replay` OpenTofu root with Bunny Storage and Infisical provider configuration, variables, and ephemeral Bunny account API-key retrieval; verify `tofu fmt -check` and `tofu validate` succeed without printing credentials.
- [x] 1.2 Provision an S3-compatible Bunny Storage zone in Frankfurt through `bunnynet_storage_zone` with `type = "S3"`; verify the rendered plan creates the S3-enabled zone and protects it from accidental destruction.
- [x] 1.3 Record Bunny S3 preview limitations: private credentialed access, non-configurable wildcard CORS, and ten-day multipart-session expiry without automatic completed-media expiration; verify no unsupported ACL, CORS, or lifecycle resource is rendered.
- [x] 1.4 Operator: add the Bunny account API key at `/raid-replay/object-storage/bunnynet-api-key`, apply the configuration, then store the created zone name and password as the application S3 access key and secret in Infisical. Verify credentialed path-style access to `https://de-s3.storage.bunnycdn.com`, wildcard CORS preflight, and denied unauthenticated access. To cancel before media is uploaded, remove `prevent_destroy` temporarily and destroy the storage zone.

## 2. Kubernetes Application

- [x] 2.1 Create the `kubernetes/apps/raid-replay` Helm chart with ApplicationSet discovery metadata and a locked local PostgreSQL chart dependency for an isolated PostgreSQL 17 database; verify `helm dependency build`, `helm lint`, and `helm template` render one CloudNativePG cluster and no plaintext connection data.
- [x] 2.2 Add digest-pinned Web and Worker Deployments, a Web-only ClusterIP Service, readiness and liveness probes, non-root hardening, resource configuration, and the operator-managed Forgejo pull Secret reference; verify the rendered images exactly match the approved digests and no Worker Service is rendered.
- [x] 2.3 Add one Longhorn RWX PVC mounted at `/home/app/.aspnet/DataProtection-Keys` by both workloads with compatible write permissions; verify the rendered manifests reference the same claim from Web and Worker.
- [x] 2.4 Add Infisical authentication and static-secret synchronization for the application configuration, Battle.net, Warcraft Logs, and Bunny S3 values, and map the CloudNativePG generated connection URI to `ConnectionStrings__raidreplay`; verify rendered manifests contain only Secret references and no credential values.

## 3. Network Security

- [x] 3.1 Add a Cilium policy selecting the Web workload that allows ingress only from Newt and egress only to DNS, the Raid Replay PostgreSQL Service, `de-s3.storage.bunnycdn.com`, `www.warcraftlogs.com`, `oauth.battle.net`, and `eu.api.blizzard.com` on the required ports; verify `helm template` renders no broad CIDR or wildcard FQDN allowance.
- [x] 3.2 Add a Cilium policy selecting the Worker workload that denies application ingress and allows egress only to DNS, the Raid Replay PostgreSQL Service, `de-s3.storage.bunnycdn.com`, and `www.warcraftlogs.com` on the required ports; verify the rendered Worker policy has no Battle.net allowance.
- [x] 3.3 Update the existing Newt Cilium policy to allow only the Raid Replay Web Service HTTP port as its new backend; verify the rendered policy does not grant Newt access to the Worker or PostgreSQL workload.
- [x] 3.4 After application sync, verify Cilium policy status and runtime connectivity: approved Web and Worker dependencies succeed, while an unapproved external endpoint and Worker-to-Battle.net connection are denied.

## 4. External Release Gates

- [x] 4.1 Coordinate a Raid Replay source release that configures trusted forwarded-header handling for the Pangolin and Newt proxy path; verify a pre-production request preserves `https://raid-dev.0x10d.tech` for HTTPS redirects and both Battle.net and Warcraft Logs callback URLs. Do not enable public traffic until this passes.
- [x] 4.2 Operator: create the Kubernetes Forgejo image-pull Secret using a dedicated `read:package` credential and configure the Pangolin resource for `raid-dev.0x10d.tech` to target the Newt Web backend; verify Kubernetes pulls both private images and the public hostname reaches only the Web Service. Revoke the credential and disable the Pangolin resource to cancel exposure.
- [x] 4.3 Operator: run and verify the Raid Replay database migration with the production connection before the first application sync and before every schema-changing release; record the release and migration result without printing connection data. Do not sync an incompatible release if migration fails; retain the existing database and roll back only to a schema-compatible image digest.

## 5. Deployment Validation

- [x] 5.1 Sync the Raid Replay application only after CloudNativePG, the object bucket, the pull Secret, forwarded-header release, and required migration are ready; verify Web readiness at `/health`, Worker startup, generated database connectivity, and writable shared Data Protection keys.
- [x] 5.2 Validate the public production flow through Pangolin: Battle.net login, Warcraft Logs OAuth callback, public report import, direct browser multipart upload from `https://raid-dev.0x10d.tech`, and authorized playback; verify unapproved browser origins and unauthorized media access fail.
