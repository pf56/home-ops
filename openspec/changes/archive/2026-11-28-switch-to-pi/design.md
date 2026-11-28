# Design

## Context

The workstation's AI aspect generates two profiles that currently extend `nolabs-ai/opencode`. That base supplies workspace and runtime policy as well as paths and a startup hook specific to OpenCode. The `pizza` nixpkgs pin already supplies `pi-coding-agent` 1.5.2, including a built-in MCP client with a different configuration and credential substitution format.

## Goals / Non-Goals

**Goals:** Keep the package and profile definitions declarative, preserve the dev/homelab split, and compare the resolved sandbox policies before switching the default workflow.

**Non-Goals:** Do not migrate OpenCode history, modify the cluster-side identity, install third-party Pi MCP extensions, or add new host credential grants.

## Decisions

- **Build Pi profiles on nono's `default` profile.** The installed nono lists no Pi base. Keep credential denials and disabled capability elevation, explicitly select workspace read/write and the needed Nix/runtime/Git groups, and grant only Pi state and the relevant existing profile-specific paths. Compare the effective policies with their OpenCode counterparts; do not inherit OpenCode directories, application-specific hooks, or unrelated credential paths just to reuse its base.
- **Select each Pi agent directory via `PI_CODING_AGENT_DIR` in its nono profile.** Generate an `mcp.json` and the existing operator-handoff guidance there through Home Manager, with session and login state writable separately from managed files. A shared directory would make Trilium configuration visible in dev and make the boundary depend on client behavior when the phantom credential is absent. Separate state can require the operator to sign in to the model provider once per profile.
- **Use Pi's built-in MCP transports.** Grafana remains a local stdio server; use an immutable launcher to supply the existing token file only to the child process at runtime rather than serializing it into Pi's configuration or putting it in Pi's environment. This retains the existing exact-file sandbox read grant for Grafana; it does not make the token supervisor-only. Trilium is configured only in `pi-homelab`: use Pi's environment substitution for the existing nono-provided phantom bearer and retain the upstream and `/mcp` route restriction.
- **Reuse the existing non-secret kubeconfig and exec helper.** The existing names can remain even after the client switch, allowing both profiles to use the same kubeconfig during migration without changing the ServiceAccount, RBAC, SOPS entries, or the GET-only proxy. Distinguish workstation rollback from the runbook's credential revocation procedure.

## Risks / Trade-offs

- [Node HTTP proxy or CA handling differs from OpenCode] → Verify Trilium through nono with Pi's actual HTTP client. If mediation or TLS trust fails, keep the fallback; do not disable verification or expose the real token.
- [A local profile resolves differently from the OpenCode package profile] → Review effective permissions and check both the capabilities that must work and the sensitive paths that must remain inaccessible. Probe access without reading or printing credentials.
- [Staged rollout requires two activations] → Keep a known-good OpenCode configuration and document the rollback before the operator starts the cutover.

## Migration Plan

1. Add Pi and both profiles to the workstation configuration without removing the managed OpenCode setup. Check Nix evaluation and the resolved nono profiles before activation.
2. The operator activates the additive configuration on `pizza`, signs in to Pi as needed, and runs the documented checks for both profiles, including a permitted Kubernetes read, credential denials, and profile-specific MCP availability. No administrative Kubernetes action is needed for normal cutover; an administrator can separately confirm the unchanged RBAC with non-mutating checks if needed.
3. After the operator confirms both profiles pass, remove the managed OpenCode launch setup in a second activation. Leave personal state and cluster credentials untouched.
4. If either phase fails, return to the known-good OpenCode configuration or NixOS generation that still provides it. Do not rotate or revoke the shared Kubernetes token merely to roll back the client switch.
