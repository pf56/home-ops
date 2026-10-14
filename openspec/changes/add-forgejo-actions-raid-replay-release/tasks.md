## 1. Forgejo Actions

- [ ] 1.1 Configure the Forgejo NixOS service to enable Actions while preserving its private access, SQLite, package registry, dump, and backup behavior; run `nix fmt` and the repository's deterministic Forgejo host evaluation without exposing secrets.
- [ ] 1.2 Determine and pin a Forgejo-compatible runner executor and image builder that can execute the required artifact and container-image workflow without a host Docker socket or privileged container; verify the selected runner version and labels work with the deployed Forgejo version in a disposable trusted repository.

## 2. Raid Replay Release Runner

- [ ] 2.1 Add the dedicated repository-scoped Raid Replay release runner to the existing Raid Replay Helm chart in the `raid-replay` namespace, including its release label, rootless execution configuration, and references to operator-managed registration and generated database Secrets; verify `helm lint` and `helm template` render no credential values or Kubernetes/Argo CD credentials.
- [ ] 2.2 Add a Cilium policy for the release runner that permits only DNS, `raid-replay-postgresql-rw:5432`, and HTTPS to the internal Forgejo origin and registry; verify the rendered policy has no broad CIDR, wildcard FQDN, host-socket, privileged-container, or Kubernetes API allowance.
- [ ] 2.3 Operator: create and inject a repository-scoped Forgejo runner-registration Secret without committing it, then register the runner only with the trusted Raid Replay repository; verify it cannot accept a job from another repository and revoke or rotate the registration material if registration is abandoned.
- [ ] 2.4 After deployment, verify from the release runner that its service account has no Kubernetes write permissions and it has no Argo CD or `home-ops` Git credential; verify approved PostgreSQL and Forgejo/registry connections work while an unapproved destination is denied.

## 3. Migration-Gated Release Workflow

- [ ] 3.1 Coordinate the separate private Raid Replay repository to add a protected release workflow that builds a migration bundle artifact, serializes releases, runs the bundle with a database-level migration lock, and does not log connection material; verify a retry after an interrupted migration does not reapply an already recorded revision.
- [ ] 3.2 Configure that workflow to build and publish both immutable Web and Worker images only after the migration artifact succeeds, with all artifacts identifying the same immutable source revision; verify an intentionally failing migration publishes neither final image.
- [ ] 3.3 Verify the production-capable workflow is available only from the trusted release path and ordinary builds use a runner without the database connection; verify the workflow has no `home-ops`, Kubernetes, or Argo CD deployment credential.

## 4. Image Updater Promotion

- [ ] 4.1 Operator: create a distinct Forgejo `read:package` registry identity for Image Updater and store its Kubernetes credential only in the `argocd` namespace; verify it can discover Raid Replay package metadata but cannot publish packages or access the application database.
- [ ] 4.2 Add Raid Replay Web and Worker discovery and Helm manifest targets to the Image Updater configuration so its existing Git write-back selects only final immutable release images; verify rendered configuration identifies both image values and contains no credential values.
- [ ] 4.3 Publish a disposable successful release and verify Image Updater, not the Actions workflow, commits both selected digest references to `home-ops`; verify Argo CD reconciles that commit without an Actions-initiated synchronization.

## 5. Compatibility And Release Validation

- [ ] 5.1 Run the first migration-gated release and verify Image Updater Git write-back, Argo CD rollout health, and Web and Worker database connectivity.
- [ ] 5.2 Document and validate an expand/deploy/contract release procedure: verify the previous application version remains functional after an additive migration, and require an operator-led recovery decision rather than an incompatible image rollback after destructive schema cleanup.
