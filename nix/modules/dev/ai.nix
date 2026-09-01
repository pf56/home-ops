{ lib, ... }:
{
  den.aspects.ai = {
    nixos =
      { user, ... }:
      {
        users.groups.grafana-mcp = { };
        users.users.${user.userName}.extraGroups = [ "grafana-mcp" ];

        sops.secrets = {
          "ai/grafana-mcp-token" = {
            owner = "pfriedrich";
            group = "grafana-mcp";
            mode = "0440";
          };
          "ai/trilium-mcp-token" = {
            owner = "pfriedrich";
            mode = "0400";
          };
          "ai/kubernetes-token" = {
            owner = "pfriedrich";
            mode = "0400";
          };
          "ai/kubernetes-ca" = {
            owner = "pfriedrich";
            mode = "0400";
          };
        };
      };

    homeManager =
      { osConfig, pkgs, ... }:
      let
        kubernetesExecCredential = pkgs.writeShellApplication {
          name = "opencode-kubernetes-credential";
          text = ''
            if [ -z "''${KUBERNETES_BEARER_TOKEN:-}" ]; then
              echo "KUBERNETES_BEARER_TOKEN is not available" >&2
              exit 1
            fi

            printf '%s\n' '{"apiVersion":"client.authentication.k8s.io/v1","kind":"ExecCredential","status":{"token":"'"$KUBERNETES_BEARER_TOKEN"'"}}'
          '';
        };
      in
      {
        home.packages = with pkgs; [
          kubectl
          nono
          openspec
          skills
        ];

        programs.opencode = {
          enable = true;
          enableMcpIntegration = true;
          context = ''
            ## Sandbox and Operator Handoff

            This session runs inside a nono sandbox. The sandbox enforces filesystem, network, and credential capabilities. Do not bypass it, automatically widen its permissions, or treat it as a command allowlist to work around.

            - Do not read, print, copy, or request raw credentials. Approved integrations may receive authentication from the environment, but credential values must remain inaccessible to the agent's work product.
            - Do not use SSH, SCP, or other remote administration to connect to machines. Do not decrypt secrets or perform destructive remote operations such as infrastructure destruction, cluster deletion, or irreversible data cleanup.
            - When an operation is blocked by the sandbox or requires privileged access, stop and report the exact operation, path or host, and error. State clearly that it was not performed.
            - Guide the operator through the manual procedure outside the sandbox. Include prerequisites, a command or procedure using placeholders instead of secrets, expected verification, and rollback or cancellation steps.
            - Do not recommend profile changes or permission allowlisting by default. Only describe a minimal additional read-only capability when the operator explicitly asks for it and the access is non-sensitive.
          '';
        };

        xdg.configFile = {
          "kubernetes/opencode-kubeconfig".text = builtins.toJSON {
            apiVersion = "v1";
            kind = "Config";
            clusters = [
              {
                name = "homelab";
                cluster.server = "https://kube.internal.paulfriedrich.me:6443";
              }
            ];
            contexts = [
              {
                name = "opencode@homelab";
                context = {
                  cluster = "homelab";
                  user = "opencode";
                };
              }
            ];
            current-context = "opencode@homelab";
            users = [
              {
                name = "opencode";
                user.exec = {
                  apiVersion = "client.authentication.k8s.io/v1";
                  command = lib.getExe kubernetesExecCredential;
                  interactiveMode = "Never";
                };
              }
            ];
          };

          "nono/profiles/opencode-homelab.json".text = builtins.toJSON {
            extends = "opencode";
            meta = {
              name = "opencode-homelab";
            };
            groups = {
              include = [ "nix_runtime" ];
            };
            filesystem = {
              read_file = [
                "/run/secrets/ai/grafana-mcp-token"
                "$HOME/.config/kubernetes/opencode-kubeconfig"
              ];
            };
            network = {
              credentials = [
                "kubernetes"
                "trilium"
              ];
              custom_credentials.kubernetes = {
                upstream = "https://kube.internal.paulfriedrich.me:6443";
                credential_key = "file://${osConfig.sops.secrets."ai/kubernetes-token".path}";
                env_var = "KUBERNETES_BEARER_TOKEN";
                inject_header = "Authorization";
                credential_format = "Bearer {}";
                endpoint_rules = [
                  {
                    method = "GET";
                    path = "/**";
                  }
                ];
                # The cluster CA is supervisor-only and is not a sandbox filesystem grant.
                tls_ca = osConfig.sops.secrets."ai/kubernetes-ca".path;
              };
              custom_credentials.trilium = {
                upstream = "https://trilium.internal.paulfriedrich.me";
                credential_key = "file://${osConfig.sops.secrets."ai/trilium-mcp-token".path}";
                env_var = "TRILIUM_MCP_API_TOKEN";
                inject_header = "Authorization";
                credential_format = "Bearer {}";
                endpoint_rules = [
                  {
                    method = "*";
                    path = "/mcp";
                  }
                ];
              };
            };
            environment.set_vars.KUBECONFIG = "$HOME/.config/kubernetes/opencode-kubeconfig";
          };

          "nono/profiles/opencode-dev.json".text = builtins.toJSON {
            extends = "opencode";
            meta = {
              name = "opencode";
            };
            groups = {
              include = [ "nix_runtime" ];
            };
            filesystem = {
              allow = [
                "$HOME/.aspire"
                "$HOME/.aspnet"
                "$HOME/.dotnet"
                "$HOME/.local/share/dotnet/runfile"
                "$HOME/.local/share/NuGet"
                "$HOME/.nuget"
              ];
              read_file = [
                "/run/secrets/ai/grafana-mcp-token"
              ];
            };
          };
        };

        programs.mcp = {
          enable = true;
          servers = {
            grafana = {
              command = "${lib.getExe pkgs.mcp-grafana}";
              env = {
                GRAFANA_URL = "https://dashboard.internal.paulfriedrich.me";
                GRAFANA_SERVICE_ACCOUNT_TOKEN.file = osConfig.sops.secrets."ai/grafana-mcp-token".path;
              };
            };

            trilium = {
              url = "https://trilium.internal.paulfriedrich.me/mcp";
              headers.Authorization = "Bearer {env:TRILIUM_MCP_API_TOKEN}";
            };
          };
        };

        xdg.configFile."opencode/opencode.json".text = builtins.toJSON {
          autoupdate = false;
          share = "disabled";
        };
      };
  };
}
