# Proposal

## Why

Switch the `pizza` workstation from OpenCode to Pi without losing the existing development and homelab workflows or weakening their nono boundaries.

## What Changes

- Install Pi from the workstation's pinned nixpkgs and add separate `pi-dev` and `pi-homelab` nono profiles. Keep `.NET` development access in dev and the existing Kubernetes and Trilium credential routes in homelab.
- Configure Pi's built-in MCP client for Grafana in both profiles and Trilium in homelab. Preserve the current credential scopes and sandbox operator-handoff guidance.
- Reuse the existing non-secret Kubernetes client configuration, ServiceAccount, and GET-only nono mediation. Do not rename cluster resources, rotate tokens, or change RBAC as part of the switch.
- **BREAKING (after verification):** Retire the managed OpenCode package, configuration, and `opencode-*` profiles once both Pi profiles have passed workstation smoke tests. Keep OpenCode available until then. Importing OpenCode sessions, personal settings, or plugins is out of scope.

## Capabilities

### New Capabilities

- `workstation-coding-agent`: Declarative Pi installation and distinct nono profiles for development and homelab, with profile-scoped integrations and a verified cutover.

### Modified Capabilities

- `opencode-kubernetes-access`: Move the existing sandboxed read-only Kubernetes workflow to Pi while preserving its identity, access limits, and credential mediation.

## Impact

- `nix/modules/dev/ai.nix`: workstation packages, nono profiles, Pi configuration, and MCP wiring. The pinned nixpkgs already provides Pi; no lockfile update is needed.
- `kubernetes/infrastructure/opencode-kubernetes-access/README.md`: verification, cutover, and rollback instructions for Pi. The existing Helm chart and encrypted secrets remain unchanged.
