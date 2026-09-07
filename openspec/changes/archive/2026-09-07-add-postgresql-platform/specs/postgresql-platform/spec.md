## Purpose

Provide applications with a uniform, GitOps-managed way to provision isolated PostgreSQL databases while allowing each application to choose an approved PostgreSQL major version.

## ADDED Requirements

### Requirement: GitOps-managed PostgreSQL control plane
The platform SHALL install and manage a PostgreSQL controller through the Kubernetes infrastructure ApplicationSet, independently from applications that provision databases.

#### Scenario: Controller is reconciled before a consuming application
- **WHEN** an operator syncs the PostgreSQL infrastructure application before an application containing a database declaration
- **THEN** the database custom resource kind is available for the application to reconcile

### Requirement: Standard application database declaration
The platform SHALL provide a reusable local Helm chart that application charts can consume to declare a PostgreSQL database without embedding controller-specific resource definitions.

#### Scenario: Application declares a database
- **WHEN** an application chart enables the reusable database chart with valid database values
- **THEN** rendering produces a PostgreSQL database resource in the application's namespace

### Requirement: Isolated single-instance databases
Each application database declaration SHALL provision one isolated PostgreSQL instance backed by a Longhorn persistent volume claim in the application's namespace.

#### Scenario: Valid database declaration is rendered
- **WHEN** the reusable database chart is rendered with a valid storage size
- **THEN** the resulting database resource requests exactly one PostgreSQL instance and Longhorn-backed storage

### Requirement: Supported PostgreSQL version selection
The reusable database chart SHALL allow an application to select from a documented set of approved PostgreSQL major versions and SHALL reject unsupported versions during Helm rendering.

#### Scenario: Supported version is selected
- **WHEN** an application selects an approved PostgreSQL major version
- **THEN** the rendered database resource uses the platform-maintained image for that version

#### Scenario: Unsupported version is selected
- **WHEN** an application selects a PostgreSQL major version outside the approved set
- **THEN** Helm rendering fails with an actionable validation error

### Requirement: Application connection discovery
For every provisioned database, the platform SHALL provide the application namespace with a stable read/write service endpoint and generated application credentials without storing credential values in Git.

#### Scenario: Database becomes ready
- **WHEN** the PostgreSQL controller reports a provisioned database as ready
- **THEN** the application can obtain its generated credentials from a Kubernetes Secret and connect through the database's read/write service endpoint

### Requirement: Initial durability scope
The initial platform SHALL not configure high availability, scheduled backups, remote backup storage, WAL archiving, or VolSync replication for provisioned databases.

#### Scenario: Initial database resource is rendered
- **WHEN** the reusable database chart is rendered with valid values
- **THEN** it contains no backup schedule, remote backup configuration, replication configuration, or multi-instance availability setting
