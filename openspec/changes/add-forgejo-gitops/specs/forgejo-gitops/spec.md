## Purpose

Provide an internal source-control service that can host `home-ops` and other small private repositories while supplying Argo CD with a recoverable GitOps source.

## ADDED Requirements

### Requirement: Internal Forgejo service
The system SHALL provide Forgejo at `git.internal.paulfriedrich.me` on `10.0.60.8`. Its web interface SHALL be reachable only from the internal network and Tailscale. Forgejo SHALL serve Git SSH on TCP port 2222, while administrative OpenSSH remains available on TCP port 22.

#### Scenario: Internal user accesses Forgejo
- **WHEN** an internal-network or Tailscale user connects to the Forgejo web endpoint or the Git SSH endpoint
- **THEN** the web interface is available over HTTPS and the Git SSH clone URL uses `git.internal.paulfriedrich.me` on port 2222

#### Scenario: External network attempts Forgejo access
- **WHEN** a client outside the internal network and Tailscale attempts to reach the Forgejo web or Git SSH endpoint
- **THEN** the endpoint is not exposed to that client

### Requirement: Private lightweight forge
Forgejo SHALL default newly created repositories to private. The service SHALL not enable Git LFS or Forgejo Actions.

#### Scenario: Repository is created
- **WHEN** an authorized user creates a repository without changing visibility
- **THEN** the repository is private and does not offer LFS or Actions workloads

### Requirement: Forgejo state recovery
The system SHALL create retained backups sufficient to restore Forgejo repository data, metadata, and service secrets. GitHub SHALL retain a complete mirror of `home-ops` as the sole off-site Git history mirror.

#### Scenario: Forgejo state requires restoration
- **WHEN** Forgejo state is lost or the VM must be rebuilt
- **THEN** an operator can restore a backed-up Forgejo dump and resume serving the hosted repositories

#### Scenario: Forgejo is unavailable before restoration
- **WHEN** Forgejo cannot serve `home-ops`
- **THEN** the complete Git history remains available from the GitHub mirror for recovery

### Requirement: Argo CD Forgejo access
Argo CD and Argo CD Image Updater SHALL use one manually managed shared SSH identity with read and write access limited to the private Forgejo `home-ops` repository. Argo CD SHALL trust the Forgejo SSH host key for the port-2222 endpoint and use Forgejo as the source for GitOps reconciliation and image-update write-back.

#### Scenario: Argo CD reconciles the repository
- **WHEN** Argo CD refreshes its self-managing, root, or generated applications
- **THEN** it reads the requested revision from the Forgejo SSH repository endpoint without an SSH host-key or authentication error

#### Scenario: Image Updater publishes an image update
- **WHEN** Argo CD Image Updater selects an allowed image update for an application
- **THEN** it commits and pushes the change to the Forgejo `home-ops` repository using the shared SSH identity

### Requirement: Verified SourceHut retirement
The SourceHut `home-ops` repository SHALL remain available until Forgejo, Argo CD reconciliation, Image Updater write-back, backup recovery prerequisites, and the GitHub mirror have been verified. It SHALL be retired only after those validations succeed.

#### Scenario: Migration validation fails
- **WHEN** Forgejo access, Argo CD reconciliation, Image Updater write-back, backup recovery, or GitHub mirror validation fails
- **THEN** SourceHut remains available as the active rollback source

#### Scenario: Migration validation succeeds
- **WHEN** all Forgejo migration validations succeed
- **THEN** an operator may delete the SourceHut repository
