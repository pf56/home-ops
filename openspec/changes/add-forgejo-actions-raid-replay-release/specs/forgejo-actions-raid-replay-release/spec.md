## Purpose

Provide a trusted Forgejo Actions release path that safely migrates Raid Replay before its immutable application images enter the GitOps delivery flow.

## ADDED Requirements

### Requirement: Private Forgejo Actions execution
Forgejo SHALL enable Actions for its private repositories and accept Action jobs only through registered runners. The Raid Replay production release runner SHALL be registered only for the trusted private Raid Replay repository.

#### Scenario: Trusted release workflow is dispatched
- **WHEN** an authorized user starts the Raid Replay release workflow from its trusted repository
- **THEN** Forgejo assigns the release work to the repository-scoped release runner

### Requirement: Least-privilege release runner boundary
The Raid Replay release runner SHALL be able to resolve Forgejo and registry endpoints, cluster DNS, and the `raid-replay-postgresql-rw` PostgreSQL service. It SHALL receive only the generated Raid Replay database connection required for migrations and SHALL not receive Kubernetes or Argo CD write credentials.

#### Scenario: Release runner reaches an approved dependency
- **WHEN** the release workflow executes a migration or publishes an application image
- **THEN** the runner can reach the generated PostgreSQL service and required Forgejo endpoints

#### Scenario: Release runner reaches an unapproved destination
- **WHEN** the release runner attempts to connect outside its allowed database, DNS, Forgejo, or registry dependencies
- **THEN** network policy denies the connection

#### Scenario: Release workflow attempts direct deployment
- **WHEN** the release workflow attempts to write Kubernetes resources or trigger an Argo CD synchronization
- **THEN** it has no credential granting that authority

### Requirement: Migration-gated image publication
The trusted Raid Replay release workflow SHALL build a migration bundle from the release source revision, transfer it as a pipeline artifact to the release execution, and execute it against the production Raid Replay database before publishing either final application image. The migration execution SHALL be idempotent and prevent concurrent schema changes through a database-level lock.

#### Scenario: Migration succeeds
- **WHEN** the migration bundle for a release completes successfully
- **THEN** the workflow publishes immutable Web and Worker images built from the same source revision

#### Scenario: Migration fails
- **WHEN** the migration bundle exits unsuccessfully or cannot obtain the database migration lock
- **THEN** the workflow publishes neither final application image and reports the release as failed

#### Scenario: Migration is retried
- **WHEN** a failed or interrupted release is retried after its schema changes have been applied
- **THEN** the migration bundle completes without reapplying an already recorded schema revision

### Requirement: Image Updater owns GitOps promotion
Argo CD Image Updater SHALL discover eligible immutable Raid Replay Web and Worker images and write their selected digest references to the `home-ops` GitOps repository. The Raid Replay Actions workflow SHALL not write to that repository or invoke Kubernetes or Argo CD deployment APIs.

#### Scenario: Final images are published
- **WHEN** the release workflow publishes both final Raid Replay application images
- **THEN** Image Updater records the selected image digests through its Git write-back configuration and Argo CD reconciles the resulting desired state

### Requirement: Schema compatibility across release delivery
A migration applied before image publication SHALL preserve compatibility for the currently running application until Argo CD completes the new rollout; destructive schema removal SHALL occur only in a later release after dependent application versions no longer use the removed schema.

#### Scenario: Image rollout cannot complete after migration
- **WHEN** a compatible schema migration succeeds but Image Updater or Argo CD cannot complete the new image rollout
- **THEN** the previously running application continues to operate against the expanded schema

#### Scenario: Schema cleanup is prepared
- **WHEN** a release removes database schema previously used by an older application version
- **THEN** the removal is performed only after a prior release has stopped all supported application versions from using that schema
