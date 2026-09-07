## Purpose

Provide a private FSN1 Hetzner Object Storage bucket that supports Raid Replay's direct browser media uploads and authorized playback contract.

## ADDED Requirements

### Requirement: Private FSN1 media bucket
The system SHALL manage a dedicated private Raid Replay bucket in Hetzner Object Storage's FSN1 location through the `infrastructure/raid-replay` OpenTofu configuration. Application access credentials SHALL be supplied from Infisical rather than committed to configuration or state inputs.

#### Scenario: Object storage infrastructure is applied
- **WHEN** the Raid Replay OpenTofu configuration is applied with authorized external credentials
- **THEN** a private bucket is available through `fsn1.your-objectstorage.com` for the Raid Replay application

### Requirement: Browser-origin CORS
The bucket SHALL permit cross-origin S3 requests only from `https://raid-dev.0x10d.tech`, using `GET`, `PUT`, `POST`, and `HEAD`, and SHALL expose the `ETag` response header.

#### Scenario: Authorized browser multipart upload
- **WHEN** a browser at `https://raid-dev.0x10d.tech` uses a valid multipart presigned URL
- **THEN** the browser can submit the requested upload part and read its `ETag` response header

#### Scenario: Unapproved origin accesses storage
- **WHEN** a browser from an origin other than `https://raid-dev.0x10d.tech` attempts a cross-origin storage request
- **THEN** the bucket does not grant that origin CORS access

### Requirement: Incomplete upload cleanup without media expiration
The bucket SHALL abort incomplete multipart uploads after at least one day and SHALL not automatically delete or transition completed media objects.

#### Scenario: Multipart upload is abandoned
- **WHEN** a multipart upload remains incomplete beyond the configured cleanup interval
- **THEN** the object store aborts the incomplete upload

#### Scenario: Ready recording ages
- **WHEN** a completed media object remains in the bucket beyond the incomplete-upload cleanup interval
- **THEN** the lifecycle configuration preserves the completed object
