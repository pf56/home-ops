## 1. Object Storage Infrastructure

- [ ] 1.1 Create the `infrastructure/raid-replay` OpenTofu root with the Hetzner and Infisical provider configuration, variables, ephemeral credential retrieval, and ignored/generated-file conventions matching the existing infrastructure roots; verify `tofu fmt -check` and `tofu validate` succeed without printing credentials.
- [ ] 1.2 Provision a private FSN1 Raid Replay bucket through the supported Hetzner API provider surface and configure S3 CORS for only `https://raid-dev.0x10d.tech`; verify the rendered plan creates a private bucket and the CORS policy allows only `GET`, `PUT`, `POST`, and `HEAD` while exposing `ETag`.
- [ ] 1.3 Configure the bucket lifecycle to abort incomplete multipart uploads after at least one day without a completed-object deletion or transition rule; verify the rendered lifecycle policy has only the intended incomplete-upload cleanup action.
- [ ] 1.4 Operator: apply the Object Storage configuration after creating the required Infisical credential entries; verify the private FSN1 endpoint is reachable with application credentials, the approved browser origin passes CORS preflight, and another origin is denied. To cancel, destroy only the new infrastructure after confirming no production media was uploaded.

## 2. Kubernetes Application

- [ ] 2.1 Create the `kubernetes/apps/raid-replay` Helm chart with ApplicationSet discovery metadata and a locked local PostgreSQL chart dependency for an isolated PostgreSQL 17 database; verify `helm dependency build`, `helm lint`, and `helm template` render one CloudNativePG cluster and no plaintext connection data.
- [ ] 2.2 Add digest-pinned Web and Worker Deployments, a Web-only ClusterIP Service, readiness and liveness probes, non-root hardening, resource configuration, and the operator-managed Forgejo pull Secret reference; verify the rendered images exactly match the approved digests and no Worker Service is rendered.
- [ ] 2.3 Add one Longhorn RWX PVC mounted at `/home/app/.aspnet/DataProtection-Keys` by both workloads with compatible write permissions; verify the rendered manifests reference the same claim from Web and Worker.
- [ ] 2.4 Add Infisical authentication and static-secret synchronization for the application configuration, Battle.net, Warcraft Logs, and Hetzner S3 values, and map the CloudNativePG generated connection URI to `ConnectionStrings__raidreplay`; verify rendered manifests contain only Secret references and no credential values.

## 3. Network Security

- [ ] 3.1 Add a Cilium policy selecting the Web workload that allows ingress only from Newt and egress only to DNS, the Raid Replay PostgreSQL Service, `fsn1.your-objectstorage.com`, `www.warcraftlogs.com`, `oauth.battle.net`, and `eu.api.blizzard.com` on the required ports; verify `helm template` renders no broad CIDR or wildcard FQDN allowance.
- [ ] 3.2 Add a Cilium policy selecting the Worker workload that denies application ingress and allows egress only to DNS, the Raid Replay PostgreSQL Service, `fsn1.your-objectstorage.com`, and `www.warcraftlogs.com` on the required ports; verify the rendered Worker policy has no Battle.net allowance.
- [ ] 3.3 Update the existing Newt Cilium policy to allow only the Raid Replay Web Service HTTP port as its new backend; verify the rendered policy does not grant Newt access to the Worker or PostgreSQL workload.
- [ ] 3.4 After application sync, verify Cilium policy status and runtime connectivity: approved Web and Worker dependencies succeed, while an unapproved external endpoint and Worker-to-Battle.net connection are denied.

## 4. External Release Gates

- [ ] 4.1 Coordinate a Raid Replay source release that configures trusted forwarded-header handling for the Pangolin and Newt proxy path; verify a pre-production request preserves `https://raid-dev.0x10d.tech` for HTTPS redirects and both Battle.net and Warcraft Logs callback URLs. Do not enable public traffic until this passes.
- [ ] 4.2 Operator: create the Kubernetes Forgejo image-pull Secret using a dedicated `read:package` credential and configure the Pangolin resource for `raid-dev.0x10d.tech` to target the Newt Web backend; verify Kubernetes pulls both private images and the public hostname reaches only the Web Service. Revoke the credential and disable the Pangolin resource to cancel exposure.
- [ ] 4.3 Operator: run and verify the Raid Replay database migration with the production connection before the first application sync and before every schema-changing release; record the release and migration result without printing connection data. Do not sync an incompatible release if migration fails; retain the existing database and roll back only to a schema-compatible image digest.

## 5. Deployment Validation

- [ ] 5.1 Sync the Raid Replay application only after CloudNativePG, the object bucket, the pull Secret, forwarded-header release, and required migration are ready; verify Web readiness at `/health`, Worker startup, generated database connectivity, and writable shared Data Protection keys.
- [ ] 5.2 Validate the public production flow through Pangolin: Battle.net login, Warcraft Logs OAuth callback, public report import, direct browser multipart upload from `https://raid-dev.0x10d.tech`, and authorized playback; verify unapproved browser origins and unauthorized media access fail.
