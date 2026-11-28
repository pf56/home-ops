# OpenCode Kubernetes Access

## Purpose

Define secure, read-only Kubernetes API access for OpenCode through a dedicated ServiceAccount and a nono-mediated credential route, without exposing the real token to the sandbox.

## Requirements

### Requirement: Dedicated read-only Kubernetes identity

The system SHALL provide Pi's homelab profile with the existing dedicated Kubernetes ServiceAccount and SHALL keep it bound cluster-wide to the built-in `view` ClusterRole. The binding MUST NOT grant access to Kubernetes Secret data, resource mutation verbs, pod exec or attach, port-forwarding, token creation, or other write-capable subresources.

#### Scenario: OpenCode reads namespaced resources across namespaces

- **WHEN** a Kubernetes client in `pi-homelab` authenticates with the dedicated ServiceAccount and requests permitted namespaced resources in any namespace
- **THEN** Kubernetes SHALL allow read-only `get`, `list`, and `watch` operations covered by the `view` role

#### Scenario: OpenCode cannot read Secret data

- **WHEN** a Kubernetes client in `pi-homelab` requests Kubernetes Secret objects or Secret data with the dedicated identity
- **THEN** Kubernetes SHALL deny the request

#### Scenario: OpenCode cannot mutate cluster resources

- **WHEN** the dedicated identity is used to attempt to create, update, patch, or delete a Kubernetes resource
- **THEN** Kubernetes SHALL deny the request

#### Scenario: OpenCode cannot use privileged pod subresources

- **WHEN** the dedicated identity is used to attempt pod exec, attach, port-forward, or ServiceAccount token creation
- **THEN** Kubernetes SHALL deny the request

### Requirement: Secret stays outside the sandbox

The real ServiceAccount token SHALL be stored in the encrypted host SOPS secret set and SHALL be readable by the nono supervisor for credential mediation. Neither Pi sandbox SHALL be able to read the decrypted token path, the administrative kubeconfig, or any file containing the real token.

#### Scenario: Host configuration contains no plaintext token

- **WHEN** the repository and generated configuration are inspected
- **THEN** the ServiceAccount token SHALL appear only as encrypted SOPS data or as a runtime secret outside the sandbox

#### Scenario: Sandbox attempts direct token access

- **WHEN** a process in either Pi profile attempts to read the decrypted Kubernetes token path
- **THEN** nono SHALL deny the filesystem operation

#### Scenario: Existing administrative kubeconfig remains protected

- **WHEN** a process in either Pi profile attempts to read the administrative kubeconfig
- **THEN** nono SHALL deny the filesystem operation

### Requirement: Nono mediates Kubernetes authentication

The generated `pi-homelab` nono profile SHALL define a Kubernetes custom credential route using the supervisor-side SOPS token and the configured Kubernetes API upstream. The sandbox SHALL receive only a phantom token. The real token MUST NOT be emitted to the sandbox or injected toward any other upstream.

#### Scenario: Kubernetes request receives the real credential only at the API upstream

- **WHEN** a client in `pi-homelab` sends a permitted request with the phantom credential to the configured Kubernetes API endpoint
- **THEN** nono SHALL replace the phantom credential with the real ServiceAccount token only for that upstream request

#### Scenario: Phantom credential is used outside the Kubernetes upstream

- **WHEN** a client sends the sandbox-visible phantom credential to another upstream
- **THEN** nono SHALL NOT inject the Kubernetes ServiceAccount token there

### Requirement: Kubernetes client configuration is non-secret

The system SHALL provide `pi-homelab` with a kubeconfig and fixed credential helper that contain no real bearer token or administrative client key. The profile SHALL select this kubeconfig by default for Kubernetes clients.

#### Scenario: kubectl performs discovery through the configured profile

- **WHEN** Pi invokes kubectl in `pi-homelab` with the default configuration
- **THEN** kubectl SHALL use the non-secret kubeconfig and authenticate through the nono phantom credential flow

#### Scenario: Credential helper output is generated at runtime

- **WHEN** kubectl invokes the configured exec credential helper
- **THEN** the helper SHALL emit Kubernetes ExecCredential data containing only the sandbox-visible phantom credential

### Requirement: Credential route permits read-only API traffic

The Kubernetes credential route SHALL permit only GET requests required for Kubernetes discovery and read-only API access. The route MUST preserve general network access for model providers and Git operations.

#### Scenario: Read-only API request succeeds

- **WHEN** a Kubernetes client in `pi-homelab` performs a GET request for discovery, a permitted API resource, a watch, or pod logs
- **THEN** the request SHALL be eligible for proxy forwarding and subject to the ServiceAccount RBAC permissions

#### Scenario: Mutating HTTP request is blocked by the route

- **WHEN** a client sends a POST, PUT, PATCH, or DELETE request through the Kubernetes credential route
- **THEN** the nono route SHALL reject the request before it reaches the Kubernetes API

#### Scenario: Existing non-Kubernetes network remains available

- **WHEN** Pi connects to its configured model or Git services
- **THEN** the Kubernetes credential route SHALL NOT block those connections

### Requirement: Bootstrap and rotation are operator-verifiable

The system SHALL document administrative prerequisites, bootstrap, verification, rotation, and rollback for the existing ServiceAccount token used by `pi-homelab`. Validation MUST distinguish local checks from cluster operations that require an administrative kubeconfig. Rolling back only the coding agent MUST NOT require token rotation or revocation.

#### Scenario: Operator bootstraps the credential

- **WHEN** an operator with administrative cluster access follows the bootstrap procedure
- **THEN** the dedicated ServiceAccount, read-only binding, host SOPS token, and `pi-homelab` profile SHALL be connected without committing plaintext credentials

#### Scenario: Operator verifies authorization boundaries

- **WHEN** the operator runs the documented positive and negative checks
- **THEN** permitted reads SHALL succeed and Secret or mutation checks SHALL be denied

#### Scenario: Operator rotates or revokes access

- **WHEN** the operator follows the documented credential rotation or revocation procedure
- **THEN** the old token SHALL be revoked or invalidated and Pi SHALL no longer authenticate with it
