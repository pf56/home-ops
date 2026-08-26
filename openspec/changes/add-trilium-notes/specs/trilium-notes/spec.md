## Purpose

Provide a private, self-hosted TriliumNext knowledge base that preserves notes and attachments through cluster failures.

## ADDED Requirements

### Requirement: Internal knowledge-base access
The system SHALL make the TriliumNext web interface available over HTTPS at `trilium.internal.paulfriedrich.me` and SHALL not create a public route for the service.

#### Scenario: Internal user opens Trilium
- **WHEN** an authorized user on the internal network navigates to `https://trilium.internal.paulfriedrich.me`
- **THEN** the user reaches the TriliumNext web interface over HTTPS

#### Scenario: No public service exposure
- **WHEN** the Kubernetes application is rendered
- **THEN** it contains no public hostname or public-load-balancer route for TriliumNext

### Requirement: Native account authentication
The system SHALL retain TriliumNext's native account authentication and SHALL not configure an external identity provider or proxy authentication for the service.

#### Scenario: User signs in natively
- **WHEN** a user accesses the TriliumNext login screen
- **THEN** the user can authenticate with credentials managed by TriliumNext

### Requirement: Persistent knowledge-base data
The system SHALL persist TriliumNext data on a 20 Gi Kubernetes persistent volume and SHALL run only one writable TriliumNext instance at a time.

#### Scenario: Pod replacement preserves notes
- **WHEN** the TriliumNext pod is replaced without deleting its persistent volume
- **THEN** the replacement instance can access the previously stored knowledge-base data

### Requirement: Scheduled off-cluster backups
The system SHALL create a daily backup of the TriliumNext persistent data directory through the cluster's established VolSync/restic backup service and retain daily, weekly, monthly, and yearly recovery points.

#### Scenario: Daily backup is scheduled
- **WHEN** the deployed Kubernetes resources are inspected
- **THEN** a VolSync replication source schedules a daily backup of the TriliumNext data volume

#### Scenario: Backup retention is configured
- **WHEN** the deployed Kubernetes resources are inspected
- **THEN** the backup policy retains seven daily, four weekly, twelve monthly, and one yearly recovery points
