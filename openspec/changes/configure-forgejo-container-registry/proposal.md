## Why

Forgejo's package registry is enabled by default, but the current declaration relies on implicit defaults and the Nginx proxy has no image-upload request-size limit. Container image pushes therefore risk failing at the proxy or exhausting the Forgejo VM's local storage without a declared retention and recovery posture.

## What Changes

- Explicitly enable Forgejo packages and the repository Packages unit so the container registry is intentional and remains enabled across upstream default changes.
- Configure Nginx to accept bounded OCI image uploads through Forgejo's existing HTTPS endpoint, including its fixed `/v2` registry path.
- Configure bounded local package storage for container images and explicitly exclude registry blobs from service backups because images can be rebuilt.
- Document and validate the least-privilege Forgejo token and Kubernetes image-pull authentication requirements for private images.

## Capabilities

### New Capabilities

- `forgejo-container-registry`: Internal OCI container image publishing, retrieval, storage management, and recovery through Forgejo.

### Modified Capabilities

- None.

## Impact

- `nix/hosts/forgejo/forgejo.nix` Forgejo and Nginx configuration.
- Forgejo local persistent storage, scheduled dump configuration, recovery expectations, and VM capacity.
- Operator-managed Forgejo access tokens and Kubernetes image-pull credentials; no credentials are stored in this repository.
