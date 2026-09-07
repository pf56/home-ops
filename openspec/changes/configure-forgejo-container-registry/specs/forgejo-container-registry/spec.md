## Purpose

Provide a private, recoverable OCI container registry through the existing internal Forgejo endpoint without operating a separate registry service.

## ADDED Requirements

### Requirement: Internal OCI registry availability
The system SHALL expose Forgejo's OCI-compatible container registry through `https://git.internal.paulfriedrich.me`, including the fixed `/v2` endpoint. The registry SHALL be explicitly enabled and Forgejo's default Packages repository unit SHALL remain available for newly created repositories. The system SHALL accept an individual image upload request up to 512 MiB through the HTTPS proxy.

#### Scenario: Authenticated client publishes an image
- **WHEN** an authenticated client pushes an OCI image with an upload request no larger than 512 MiB to `git.internal.paulfriedrich.me/<owner>/<image>:<tag>`
- **THEN** Forgejo stores the image and the client can subsequently retrieve its manifest through the OCI registry API

#### Scenario: Client uses the fixed registry endpoint
- **WHEN** an OCI client requests `https://git.internal.paulfriedrich.me/v2/`
- **THEN** the HTTPS proxy forwards the request to Forgejo rather than returning a proxy routing error

### Requirement: Bounded local registry storage
The system SHALL store registry blobs on the Forgejo VM's local persistent storage and SHALL enforce a 12 GiB default Forgejo soft quota per owner across Forgejo-managed data. Once an owner has reached the quota threshold, the system SHALL reject subsequent operations that would increase that owner's stored data.

#### Scenario: Owner exceeds storage quota
- **WHEN** an owner that has reached the 12 GiB quota attempts to push an additional image
- **THEN** Forgejo rejects the new storage-increasing operation

#### Scenario: Registry data remains on the service host
- **WHEN** an image is successfully pushed
- **THEN** its registry blobs are stored as part of Forgejo's local persistent data rather than in an external object-storage service

### Requirement: Registry backup exclusion
The system SHALL exclude local Forgejo package payload data from scheduled Forgejo dumps and the Restic backups of those dumps. A restored Forgejo service SHALL not be expected to serve images that existed only before the backup; package publishers SHALL be able to republish required images after recovery.

#### Scenario: Scheduled dump is created
- **WHEN** a scheduled Forgejo dump is created after a container image is pushed
- **THEN** the dump excludes the package payload data while retaining the Forgejo state required to recover repositories and service configuration

#### Scenario: Registry is rebuilt after recovery
- **WHEN** Forgejo is restored after its local state is lost
- **THEN** an authenticated publisher can republish a required image and an authenticated client can pull the republished image

### Requirement: Private registry access
Private container images SHALL require authenticated access, and publishing credentials SHALL be limited to the Forgejo package-write capability needed by the publisher.

#### Scenario: Unauthorized image pull
- **WHEN** an unauthenticated client attempts to pull a private container image
- **THEN** the registry denies the request without disclosing the image layers
