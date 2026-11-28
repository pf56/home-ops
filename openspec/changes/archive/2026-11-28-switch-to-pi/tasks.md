# Tasks

## 1. Add Pi and the two nono profiles

- [x] 1.1 Add `pkgs.pi-coding-agent` to the workstation AI aspect while leaving OpenCode in place. Format the Nix changes and verify that `pizza`'s Home Manager configuration evaluates with both packages and no lockfile changes.
- [x] 1.2 Generate `pi-dev` and `pi-homelab` from nono's `default` profile, with separate Pi agent directories and the existing operator-handoff guidance. Validate the generated profiles and compare their effective workspace permissions, credential denials, disabled capability elevation, Nix/Git access, and profile-specific grants with the existing profiles.
- [x] 1.3 Wire the built-in Pi MCP client to the existing Grafana stdio integration in both profiles and to the mediated Trilium route only in homelab. Inspect both generated MCP configurations and the Grafana launcher to verify that no token values enter generated files or Pi's environment and that the Grafana file grant stays narrowly scoped.
- [x] 1.4 Wire `pi-homelab` to the existing non-secret kubeconfig and helper. Verify in generated configuration that Kubernetes mediation retains its upstream, supervisor-only token and CA, and GET-only rule, and that none of that wiring is present in `pi-dev`.
- [x] 1.5 Update `kubernetes/infrastructure/opencode-kubernetes-access/README.md` for both Pi profiles. Review that it contains prerequisites, safe smoke checks and expected results, a cutover gate, and client rollback independent of credential revocation, while retaining the bootstrap and rotation procedures.

## 2. Verify the additive rollout

- [x] 2.1 Operator: activate the additive configuration on `pizza` and sign in to the model provider as needed. In both profiles, verify Pi startup, a model response, workspace and Git access, and a read-only Grafana call. In dev, verify .NET access and the absence of the managed Trilium and Kubernetes access. Record results before proceeding.
- [x] 2.2 Operator: in `pi-homelab`, verify a read-only Trilium call and Kubernetes discovery and a permitted read via the default kubeconfig. Verify that the sensitive Kubernetes paths and the Trilium token file cannot be opened from either profile without reading their contents, and confirm the documented GET-only and RBAC boundaries without live mutation. Record any separately needed administrative verification as operator work.

The operator confirmed the [runbook checks](../../../kubernetes/infrastructure/opencode-kubernetes-access/README.md#pi-rollout-and-verification)
passed on `pizza`, including the Kubernetes pod list and the proxy's 403 for the POST permission check.

## 3. Retire the managed OpenCode setup

- [x] 3.1 Only after both profiles pass, remove the managed OpenCode package, client configuration, and launch profiles. Format and evaluate the result, verifying that Pi's profiles and shared kubeconfig are still generated and neither personal state nor cluster resources are removed.
- [x] 3.2 Operator: activate the cutover generation and confirm both Pi profiles still launch with their expected integrations and the managed OpenCode setup is absent. If a regression occurs, restore the prior workstation generation and leave the cutover task open.

The operator confirmed both Pi profiles passed their post-cutover launch and
integration checks on `pizza`. Local inspection confirmed `pi` is on PATH and
the managed OpenCode binary and launch profiles are absent.
