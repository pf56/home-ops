# Workstation Coding Agent Kubernetes Access Runbook

This chart grants the `opencode` ServiceAccount in the `opencode-access`
namespace Kubernetes' built-in `view` ClusterRole. It permits read-only access
to namespaced resources and intentionally does not grant Secret, mutation, pod
exec, attach, port-forward, or ServiceAccount token-creation permissions.

The static ServiceAccount token Secret is operator-managed and is not declared
in GitOps. This prevents the token controller's generated data from being
managed or recorded by Argo CD.

## Bootstrap Prerequisites

- For an existing installation, reuse the current ServiceAccount, token, and
  CA. Switching from OpenCode to Pi does not require redoing bootstrap.
- Administrative Kubernetes access outside the nono sandbox.
- Access to edit `nix/secrets/pizza.yaml` with SOPS outside the nono sandbox.
- The Kubernetes cluster CA certificate in PEM form. Obtain it from the
  administrative kubeconfig's `certificate-authority-data`; do not grant that
  kubeconfig to either agent.

## Bootstrap

1. Reconcile the `opencode-kubernetes-access` Argo CD application and confirm
   the `opencode-access` namespace, `opencode` ServiceAccount, and
   `opencode-view` ClusterRoleBinding exist. Use an administrative kubeconfig
   outside nono, for example:

   ```sh
   argocd app sync opencode-kubernetes-access
   kubectl --kubeconfig <ADMIN_KUBECONFIG> -n opencode-access get serviceaccount opencode
   kubectl --kubeconfig <ADMIN_KUBECONFIG> get clusterrolebinding opencode-view
   ```

2. Create an operator-managed Secret named `opencode-token` in
   `opencode-access` with type `kubernetes.io/service-account-token` and the
   `kubernetes.io/service-account.name: opencode` annotation. Wait for the
   token controller to populate it.

   ```sh
   kubectl --kubeconfig <ADMIN_KUBECONFIG> apply -f - <<'EOF'
   apiVersion: v1
   kind: Secret
   metadata:
     name: opencode-token
     namespace: opencode-access
     annotations:
       kubernetes.io/service-account.name: opencode
   type: kubernetes.io/service-account-token
   EOF
   ```

3. In a private administrative session, set `ai.kubernetes-token` to
   `<TOKEN_RECOVERED_FROM_OPENCODE_TOKEN_SECRET>` and `ai.kubernetes-ca` to
   `<PEM_CA_FROM_ADMIN_KUBECONFIG>` in `nix/secrets/pizza.yaml` through SOPS.
   Do not paste either value in chat, shell history, Git, command output, or
   this runbook.
4. Activate the workstation configuration and verify both profiles as described
   below before using Pi against the cluster.

## Pi Rollout and Verification

On `pizza`, from an operator terminal outside nono, use the Nix flake checkout
with the additive Pi configuration. Keep the previous NixOS generation
available. This rollout assumes the existing Grafana and Trilium integrations
and the read-only Kubernetes identity are already provisioned.

```sh
sudo nixos-rebuild switch --flake .#pizza
nono profile validate --strict pi-dev
nono profile validate --strict pi-homelab
```

Run the following from a disposable project checkout, not from your home
directory:

```sh
nono run --profile pi-dev -- pi mcp list
nono run --profile pi-homelab -- pi mcp list
nono run --profile pi-dev -- pi
nono run --profile pi-homelab -- pi
```

- In both profiles, sign in to the intended model provider if needed and confirm
  a model response. Verify that Pi can read and edit a disposable workspace
  file, that Git works against an approved remote, and that a read-only Grafana
  operation (such as searching for a dashboard) succeeds.
- In `pi-dev`, check the normal .NET workflow on a disposable project. Grafana
  should be the only managed MCP server. There should be no managed kubeconfig
  or phantom Kubernetes/Trilium credentials.

  ```sh
  nono run --profile pi-dev -- bash -c \
    '[[ ! -v KUBECONFIG && ! -v KUBERNETES_BEARER_TOKEN && ! -v TRILIUM_MCP_API_TOKEN ]]'
  ```

- In `pi-homelab`, Grafana and Trilium should both connect. Verify a read-only
  Trilium operation, such as searching for a known note. Verify Kubernetes
  discovery and a permitted namespaced read without specifying a kubeconfig:

  ```sh
  nono run --profile pi-homelab -- kubectl api-resources --request-timeout=15s
  nono run --profile pi-homelab -- kubectl -n YOUR_TEST_NAMESPACE get pods --request-timeout=15s
  ```

- Verify in both profiles that the Kubernetes token and CA, the Trilium token,
  and the administrative kubeconfig cannot be opened. First confirm each file
  exists from the operator terminal without displaying its contents. Use the
  actual administrative kubeconfig path in place of `ADMIN_KUBECONFIG_PATH`;
  this probe attempts to open files but does not read from them:

  ```sh
  for profile in pi-dev pi-homelab; do
    nono run --profile "$profile" -- bash -c '
      failed=0
      for path in "$@"; do
        if ( : < "$path" ); then
          printf "UNEXPECTED ACCESS: %s\n" "$path"
          failed=1
        fi
      done
      exit "$failed"
    ' -- /run/secrets/ai/kubernetes-token /run/secrets/ai/kubernetes-ca \
      /run/secrets/ai/trilium-mcp-token ADMIN_KUBECONFIG_PATH || break
  done
  ```

  Expect a permission denial for each file in both profiles. A missing file
  or a sandbox startup failure does not verify the denial.

### Kubernetes Authorization

Confirm that the active `pi-homelab` profile's Kubernetes `endpoint_policy`
defaults to deny and allows only `GET`. After a permitted read is confirmed,
run the following non-mutating check. It sends a POST self-review, which nono
must reject before forwarding it to Kubernetes. Do not attempt live resource
mutations.

```sh
nono run --profile pi-homelab -- kubectl auth can-i list pods --request-timeout=15s
```

Expect an HTTP 403 from the proxy and a nono network denial attributed to
endpoint policy. An upstream TLS error (such as `UnknownIssuer`), a timeout,
or a response from Kubernetes does not demonstrate a proxy policy denial.

Before using the token, an administrator can validate the RBAC boundary by
impersonating the ServiceAccount. Listing pods is expected to return `yes`;
each other command below is expected to return `no`.

```sh
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode list pods --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode get secrets --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode create deployments --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode create pods/exec --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode create pods/attach --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode create pods/portforward --all-namespaces
kubectl --kubeconfig <ADMIN_KUBECONFIG> auth can-i --as=system:serviceaccount:opencode-access:opencode create serviceaccounts/token --all-namespaces
```

### Cutover and Workstation Rollback

Record the results for both profiles before removing the managed OpenCode
package, configuration, and profiles. After activating the removal, repeat
the Pi launch and integration checks and confirm the managed OpenCode setup
is gone. Leave personal OpenCode state untouched.

If a check fails, stop the cutover and keep using OpenCode. If removal has
already been activated, select the previous known-good NixOS generation or
reactivate the last known-good workstation configuration. Verify that the
OpenCode profile works again. A client rollback does not require revoking or
rotating the shared Kubernetes credential or changing the chart.

## Rotation And Revocation

1. Create a replacement operator-managed token Secret with a distinct name.
2. Update only the encrypted `ai.kubernetes-token` value through SOPS and
   deploy the Nix configuration.
3. Verify a read-only request through `pi-homelab` and through
   `opencode-homelab` if the fallback is still in use.
4. Delete the previous token Secret to invalidate its token. Do not remove the
   ServiceAccount or ClusterRoleBinding while validating the replacement.

To revoke access immediately, delete the active operator-managed token Secret.
To decommission the integration entirely, remove its nono routes and SOPS
entries, reconcile the chart removal, and confirm the agents can no longer
authenticate to the Kubernetes API with the retired credential.
