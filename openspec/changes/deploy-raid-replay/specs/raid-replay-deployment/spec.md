## Purpose

Provide a reproducible, GitOps-managed production deployment of Raid Replay with its database, persistent key material, and public application endpoint.

## ADDED Requirements

### Requirement: Immutable application release
The system SHALL deploy separate Raid Replay Web and Worker workloads from the approved immutable Forgejo image digests. The Web workload SHALL be available to the cluster through one HTTP Service, and the Worker workload SHALL not expose an HTTP Service.

#### Scenario: Approved release is rendered
- **WHEN** the Raid Replay application chart is rendered
- **THEN** the Web workload references `git.internal.paulfriedrich.me/pfriedrich/raid-replay-web@sha256:77d51b1ed10fdfe14dcd4445aefcd8384b77e8d8ba4531db222bb29835406e27` and the Worker workload references `git.internal.paulfriedrich.me/pfriedrich/raid-replay-worker@sha256:372b7e67e859f6741108f0c7757f37bd48ed826fff06788ad9015280c87acac2`

### Requirement: Isolated persistent dependencies
The system SHALL provision an isolated single-instance PostgreSQL database for Raid Replay through the established PostgreSQL platform and SHALL provide a shared persistent key ring to both application workloads. Database credentials and application secrets SHALL not be stored in Git.

#### Scenario: Application dependencies reconcile
- **WHEN** the PostgreSQL platform is available and the Raid Replay application syncs
- **THEN** the application namespace contains an isolated Longhorn-backed PostgreSQL instance, operator-generated database connection credentials, and one shared writable key-ring volume mounted by Web and Worker

### Requirement: Public tunneled Web access
The system SHALL expose Raid Replay only at `https://raid-dev.0x10d.tech` through the existing Pangolin and Newt tunnel path. It SHALL not create an in-cluster public gateway route for that hostname.

#### Scenario: Public request reaches Web
- **WHEN** a client requests `https://raid-dev.0x10d.tech`
- **THEN** the Pangolin resource routes the request through Newt to the Raid Replay Web Service and the application receives the public HTTPS host and scheme

### Requirement: Release prerequisites are explicit
The deployment documentation SHALL require an operator to complete any database migration before syncing a release that requires that schema. It SHALL also require a Raid Replay source release that safely processes trusted forwarded headers before public traffic is enabled.

#### Scenario: Schema-changing release is prepared
- **WHEN** an operator prepares to deploy a release with a pending database migration
- **THEN** the documented procedure requires successful migration completion before the Web or Worker workload is updated

#### Scenario: Public tunnel is enabled
- **WHEN** an operator enables the Pangolin resource for the public origin
- **THEN** the documented procedure requires verification that forwarded HTTPS scheme and host produce the registered Battle.net and Warcraft Logs callback URLs

### Requirement: Credential boundaries are preserved
The system SHALL obtain application and S3 configuration from Infisical-managed Kubernetes Secrets and SHALL reference a separately operator-managed Forgejo pull Secret for private images. It SHALL not commit credential values or Docker authentication configuration to the repository.

#### Scenario: Application pods start from private images
- **WHEN** the Raid Replay workloads are scheduled
- **THEN** Kubernetes uses the referenced operator-managed pull Secret and the workloads consume application configuration from synchronized Secrets without exposing credential values in chart values
