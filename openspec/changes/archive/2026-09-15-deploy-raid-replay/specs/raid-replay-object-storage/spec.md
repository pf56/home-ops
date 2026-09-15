## Purpose

Provide a private Bunny Storage S3-compatible zone that supports Raid Replay's direct browser media uploads and authorized playback contract.

## ADDED Requirements

### Requirement: Private Bunny S3 media zone
The system SHALL manage a dedicated S3-compatible Raid Replay storage zone in Bunny Storage's Frankfurt region through the `infrastructure/raid-replay` OpenTofu configuration. The Bunny account API key and application access credentials SHALL be supplied from Infisical rather than committed to configuration or state inputs.

#### Scenario: Object storage infrastructure is applied
- **WHEN** the Raid Replay OpenTofu configuration is applied with authorized external credentials
- **THEN** a private S3 storage zone is available through `de-s3.storage.bunnycdn.com` for the Raid Replay application

### Requirement: Browser CORS compatibility
The system SHALL use Bunny Storage's S3 endpoint for browser uploads, accepting its non-configurable wildcard CORS behavior. Authorization SHALL continue to rely on valid S3 credentials or presigned requests rather than browser-origin validation.

#### Scenario: Authorized browser multipart upload
- **WHEN** a browser at `https://raid-dev.0x10d.tech` uses a valid multipart presigned URL
- **THEN** the browser can submit the requested upload part

#### Scenario: Another origin attempts storage access
- **WHEN** a browser from any origin attempts a cross-origin storage request without valid S3 authorization
- **THEN** Bunny Storage denies the request even though its CORS response permits the origin

### Requirement: Browser multipart response validation
Before direct browser multipart uploads are enabled, the system SHALL verify that a browser can read the `ETag` returned by Bunny Storage's `UploadPart` response. The public deployment SHALL remain blocked if Bunny's non-configurable CORS response does not expose that header.

#### Scenario: Multipart response is validated
- **WHEN** an authorized staging browser uploads a multipart part through a presigned URL
- **THEN** it can read the part's `ETag` and use it to complete the multipart upload

### Requirement: Incomplete upload expiry without media expiration
The system SHALL rely on Bunny Storage's ten-day multipart-session expiry and SHALL not configure completed-media expiration or transitions.

#### Scenario: Multipart upload is abandoned
- **WHEN** a multipart upload remains incomplete beyond ten days
- **THEN** Bunny Storage expires the multipart session

#### Scenario: Ready recording ages
- **WHEN** a completed media object remains in the storage zone beyond the multipart-session expiry interval
- **THEN** Bunny Storage preserves the completed object
