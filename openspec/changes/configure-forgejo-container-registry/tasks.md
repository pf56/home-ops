## 1. Declarative Forgejo Registry

- [x] 1.1 Configure `nix/hosts/forgejo/forgejo.nix` to explicitly enable Forgejo packages, rely on Forgejo's default Packages repository unit for new repositories, enable a 12 GiB default owner soft quota, and retain local package storage; verify the managed Forgejo settings render those values.
- [x] 1.2 Set the Forgejo Nginx virtual host request-body limit to 512 MiB while preserving the existing root proxy route; verify the rendered Nginx configuration applies the limit to `/v2/` requests.
- [x] 1.3 Override the NixOS-generated `forgejo-dump` service command to use Forgejo's `--skip-package-data` option while preserving the existing dump timer, archive path, and Restic backup source; verify the rendered systemd command includes the skip option.
- [ ] 1.4 Run `nix fmt` and the repository's deterministic Nix validation for the Forgejo host; verify formatting is clean and the host configuration evaluates successfully.

## 2. Operator Provisioning And Validation

- [x] 2.1 Operator: create a dedicated Forgejo publisher token with `write:package` and a pull-only token with `read:package`, keeping token material outside the repository; verify each credential has only its intended registry capability and revoke both if validation is abandoned.
- [x] 2.2 Operator: authenticate an OCI client to `git.internal.paulfriedrich.me`, push and pull a disposable private image with a layer larger than 1 MiB and no larger than 512 MiB, and verify anonymous pulls are denied.
- [x] 2.3 Operator: create the corresponding Kubernetes image-pull credential only in the target cluster/namespace without committing its Docker config; verify a test workload can pull the private image, then remove the test workload and credential if no workload will consume the registry yet.

## 3. Backup Exclusion And Recovery Validation

- [x] 3.1 Operator: generate a current Forgejo dump after publishing the disposable image and inspect the archive; verify package payload data is absent while Git repositories and Forgejo database/configuration data remain present.
- [ ] 3.2 Operator: restore the dump into a non-production recovery environment, republish the disposable image from its build source, and pull it with an authenticated client; verify the restored service does not depend on backed-up registry blobs.
- [ ] 3.3 Operator: record the successful recovery prerequisites, image rebuild procedure, and publisher/pull credential rotation procedure in the deployment handoff without storing secret values; verify the production registry data and backups remain intact after the recovery test.
