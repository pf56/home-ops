# workstation-coding-agent Specification

## Purpose

Provide a declaratively managed coding agent on the workstation with separate nono profiles for development and homelab work.

## Requirements

### Requirement: Workstation provides sandboxed Pi workflows

The workstation configuration SHALL install `pi` and provide `pi-dev` and `pi-homelab` nono profiles. Both profiles SHALL support workspace access, model-provider connectivity, and ordinary Git operations without weakening the existing credential protections. Pi SHALL receive the existing sandbox and operator-handoff guidance.

#### Scenario: Pi starts inside either profile

- **WHEN** the operator launches Pi in a project with either profile
- **THEN** Pi can work in that project and connect to the configured model provider without requiring an unsandboxed launch

#### Scenario: Development access is profile-specific

- **WHEN** the operator uses `pi-dev` for .NET development
- **THEN** the existing .NET development paths are available, and the profile does not supply the homelab kubeconfig or Kubernetes and Trilium credential routes

### Requirement: Pi integrations retain their profile boundaries

Pi SHALL provide Grafana MCP in both profiles and Trilium MCP only in `pi-homelab`. Generated configuration MUST NOT contain plaintext tokens, broaden the existing Grafana secret-file grant, or expose the real Trilium token to either sandbox.

#### Scenario: MCP availability follows the selected profile

- **WHEN** the operator checks integrations inside each Pi profile
- **THEN** Grafana connects in both profiles and Trilium connects only in `pi-homelab`

#### Scenario: Trilium uses the mediated credential

- **WHEN** Pi connects to the configured Trilium MCP endpoint in `pi-homelab`
- **THEN** nono mediates authentication for that endpoint and the sandbox cannot read the real Trilium token file

### Requirement: OpenCode retirement follows verified Pi cutover

The managed OpenCode package, configuration, and launch profiles SHALL remain available for rollback until the operator verifies both Pi profiles. After verification, the workstation SHALL retire the managed OpenCode launch setup without deleting personal OpenCode state.

#### Scenario: A pre-cutover check is unverified or fails

- **WHEN** either Pi profile has not passed its documented workstation checks
- **THEN** the operator can continue using the existing OpenCode setup

#### Scenario: Both profiles pass the cutover checks

- **WHEN** the operator verifies both Pi profiles and activates the cutover configuration
- **THEN** Pi is the managed coding agent and OpenCode's managed package, client configuration, and profiles are no longer provided
