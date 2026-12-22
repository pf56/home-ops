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
        sandboxContext = ''
          ## Sandbox and Operator Handoff

          This session runs inside a nono sandbox. The sandbox enforces filesystem, network, and credential capabilities. Do not bypass it, automatically widen its permissions, or treat it as a command allowlist to work around.

          - Do not read, print, copy, or request raw credentials. Approved integrations may receive authentication from the environment, but credential values must remain inaccessible to the agent's work product.
          - Do not use SSH, SCP, or other remote administration to connect to machines. Do not decrypt secrets or perform destructive remote operations such as infrastructure destruction, cluster deletion, or irreversible data cleanup.
          - When an operation is blocked by the sandbox or requires privileged access, stop and report the exact operation, path or host, and error. State clearly that it was not performed.
          - Guide the operator through the manual procedure outside the sandbox. Include prerequisites, a command or procedure using placeholders instead of secrets, expected verification, and rollback or cancellation steps.
          - Do not recommend profile changes or permission allowlisting by default. Only describe a minimal additional read-only capability when the operator explicitly asks for it and the access is non-sensitive.
        '';

        dotnetPaths = [
          "$HOME/.aspire"
          "$HOME/.aspnet"
          "$HOME/.dotnet"
          "$HOME/.local/share/dotnet/runfile"
          "$HOME/.local/share/NuGet"
          "$HOME/.nuget"
        ];

        grafanaTokenPath = osConfig.sops.secrets."ai/grafana-mcp-token".path;
        grafanaUrl = "https://dashboard.internal.paulfriedrich.me";

        kubeconfig = "kubernetes/opencode-kubeconfig";
        kubeconfigPath = "$HOME/.config/${kubeconfig}";
        kubernetesUpstream = "https://kube.internal.paulfriedrich.me:6443";

        triliumUpstream = "https://trilium.internal.paulfriedrich.me";
        triliumCredential = {
          upstream = triliumUpstream;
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
        
        homelabNetwork = {
          credentials = [
            "kubernetes"
            "trilium"
          ];
          custom_credentials = {
            kubernetes = {
              upstream = kubernetesUpstream;
              credential_key = "file://${osConfig.sops.secrets."ai/kubernetes-token".path}";
              env_var = "KUBERNETES_BEARER_TOKEN";
              inject_header = "Authorization";
              credential_format = "Bearer {}";

              # Unlike legacy endpoint_rules, this denies non-GET requests
              # before the proxy attempts to forward them without credentials.
              endpoint_policy = {
                default.decision = "deny";
                allow = [
                  {
                    method = "GET";
                    path = "/**";
                  }
                ];
              };

              # The cluster CA is supervisor-only and is not a sandbox filesystem grant.
              tls_ca = osConfig.sops.secrets."ai/kubernetes-ca".path;
            };

            trilium = triliumCredential;
          };
        };

        piGrafanaMcp = pkgs.writeShellApplication {
          name = "pi-grafana-mcp";
          text = ''
            token=$(< ${lib.escapeShellArg grafanaTokenPath})
            if [[ -z "$token" ]]; then
              echo "Grafana MCP token is unavailable" >&2
              exit 1
            fi
            GRAFANA_URL=${lib.escapeShellArg grafanaUrl} \
              GRAFANA_SERVICE_ACCOUNT_TOKEN="$token" exec ${lib.getExe pkgs.mcp-grafana}
          '';
        };
        
        piMcpConfig =
          extraServers:
          builtins.toJSON {
            mcpServers = {
              grafana.command = lib.getExe piGrafanaMcp;
            }
            // extraServers;
          };

        piAgentData = name: "pi/${name}";
        piProfile = name: extraPaths: {
          extends = "default";
          meta.name = name;
          security.capability_elevation = false;
          workdir.access = "readwrite";

          groups.include = [
            "nix_runtime"
            "git_config"
            "node_runtime"
            "rust_runtime"
            "python_runtime"
            "linux_sysfs_read"
            "unlink_protection"
          ];
          
          filesystem = {
            allow = [ "$XDG_DATA_HOME/${piAgentData name}" ] ++ extraPaths;
            read = [ "$HOME/.agents/skills" ];
            write = [ "$HOME/.pi" ];
            read_file = [ grafanaTokenPath ];
          };

          environment = {
            deny_vars = [
              "GRAFANA_SERVICE_ACCOUNT_TOKEN"
              "TRILIUM_MCP_API_TOKEN"
              "KUBERNETES_BEARER_TOKEN"
              "KUBECONFIG"
            ];

            set_vars.PI_CODING_AGENT_DIR = "$XDG_DATA_HOME/${piAgentData name}";
            set_vars.PI_CLIPBOARD_OSC52 = "1";
          };
        };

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
          pi-acp
          pi-coding-agent
          skills
        ];

        xdg.dataFile = {
          "${piAgentData "pi-dev"}/AGENTS.md".text = sandboxContext;
          "${piAgentData "pi-homelab"}/AGENTS.md".text = sandboxContext;
          "${piAgentData "pi-dev"}/mcp.json".text = piMcpConfig { };
          "${piAgentData "pi-homelab"}/mcp.json".text = piMcpConfig {
            trilium = {
              url = "${triliumUpstream}/mcp";
              headers.Authorization = "Bearer \${TRILIUM_MCP_API_TOKEN}";
            };
          };
        };

        xdg.configFile = {
          "nono/profiles/pi-dev.json".text = builtins.toJSON (piProfile "pi-dev" dotnetPaths);
          "nono/profiles/pi-homelab.json".text = builtins.toJSON (
            lib.recursiveUpdate (piProfile "pi-homelab" [ ]) {
              filesystem.read_file = [
                grafanaTokenPath
                kubeconfigPath
              ];
              
              network = homelabNetwork;
              environment.set_vars.KUBECONFIG = kubeconfigPath;
            }
          );

          ${kubeconfig}.text = builtins.toJSON {
            apiVersion = "v1";
            kind = "Config";

            clusters = [
              {
                name = "homelab";
                cluster.server = kubernetesUpstream;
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
        };
      };
  };
}
