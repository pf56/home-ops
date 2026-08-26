## 1. Image and backup preparation

- [ ] 1.1 Verify the upstream rootless TriliumNext image repository and a current stable, multi-architecture release tag; record the pinned reference in the chart values without using `latest`.
- [ ] 1.2 Create the Trilium restic configuration in Infisical and provision the namespace-local Infisical universal-auth credentials through the existing secure operator workflow; do not add credentials to the repository.

## 2. GitOps application chart

- [ ] 2.1 Create the `kubernetes/apps/trilium/` local Helm chart and Argo CD discovery configuration for a dedicated `trilium` namespace.
- [ ] 2.2 Add a single-replica rootless TriliumNext StatefulSet and Service with a 20 Gi Longhorn `ReadWriteOnce` claim, its full data-directory mount, health probes, and trusted-reverse-proxy configuration.
- [ ] 2.3 Add a `trilium` CNAME for the Cilium Gateway to `nix/modules/services/nameserver/internal.paulfriedrich.me.zone`, the Nix-managed zone served by the router's nameserver role.
- [ ] 2.4 Add an HTTPS Cilium Gateway `HTTPRoute` for `trilium.internal.paulfriedrich.me` with the Trilium service as its only backend.
- [ ] 2.5 Add the Infisical restic-secret resources and a daily Longhorn-snapshot VolSync `ReplicationSource` with the established retention policy and rootless mover security context.

## 3. Declarative validation

- [ ] 3.1 Render and lint the Trilium Helm chart, verifying the StatefulSet has one replica, a 20 Gi Longhorn RWO volume, no public route, no external-auth configuration, and the expected Cilium `HTTPRoute`; evaluate the router Nix configuration to validate the internal DNS CNAME.
- [ ] 3.2 Validate the completed OpenSpec change with `openspec validate add-trilium-notes --strict`.

## 4. Deployment and recovery verification

- [ ] 4.1 Apply the router configuration, then after GitOps sync verify the Trilium pod is healthy and `https://trilium.internal.paulfriedrich.me` resolves to the Cilium Gateway and opens the native Trilium setup or login screen from the internal network.
- [ ] 4.2 Complete the initial native Trilium account setup and optionally enroll TOTP without storing user credentials in Git.
- [ ] 4.3 Verify the first VolSync/restic backup completes and perform a restore test into an isolated PVC or namespace; retain the production PVC and backup repository during rollback.
