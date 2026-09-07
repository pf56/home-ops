{ den, ... }:
{
  den.aspects.forgejo = {
    includes = [
      den.aspects.bootable
      den.aspects.server-base
    ];

    nixos =
      {
        config,
        lib,
        modulesPath,
        ...
      }:
      {
        imports = [
          (modulesPath + "/profiles/qemu-guest.nix")
          ./_disk-config.nix
          { config.facter.reportPath = ./facter.json; }
        ];

        networking = {
          hostName = "forgejo";
          firewall = {
            allowedTCPPorts = [
              22
              443
              2222
            ];
          };
        };

        services.forgejo = {
          enable = true;
          database.type = "sqlite3";
          lfs.enable = false;

          dump = {
            enable = true;
            interval = "01:00";
            backupDir = "/var/backup/forgejo";
            type = "tar.zst";
          };

          settings = {
            server = {
              DOMAIN = "git.internal.paulfriedrich.me";
              ROOT_URL = "https://git.internal.paulfriedrich.me/";
              HTTP_ADDR = "127.0.0.1";
              START_SSH_SERVER = true;
              SSH_USER = "forgejo";
              SSH_PORT = 2222;
              SSH_LISTEN_PORT = 2222;
            };

            service = {
              DISABLE_REGISTRATION = true;
              REQUIRE_SIGNIN_VIEW = true;
            };

            repository = {
              FORCE_PRIVATE = true;
              DEFAULT_PRIVATE = "private";
            };

            packages = {
              ENABLED = true;
              STORAGE_TYPE = "local";
            };

            quota = {
              ENABLED = true;
            };

            "quota.default".TOTAL = "12 GiB";

            actions.ENABLED = false;
          };
        };

        systemd.services.forgejo-dump.serviceConfig.ExecStart = lib.mkForce (
          "${lib.getExe config.services.forgejo.package} dump --type ${config.services.forgejo.dump.type}"
          + lib.optionalString (
            config.services.forgejo.dump.file != null
          ) " --file ${config.services.forgejo.dump.file}"
          + " --skip-package-data"
        );

        services.nginx = {
          enable = true;
          recommendedProxySettings = true;
          recommendedOptimisation = true;
          recommendedGzipSettings = true;
          recommendedBrotliSettings = true;

          virtualHosts."git.internal.paulfriedrich.me" = {
            forceSSL = true;
            quic = true;
            enableACME = true;
            acmeRoot = null;
            extraConfig = "client_max_body_size 512m;";
            locations."/".proxyPass = "http://127.0.0.1:3000";
          };
        };

        services.restic.backups.forgejo = {
          repositoryFile = config.sops.secrets.restic-repo.path;
          passwordFile = config.sops.secrets.restic-password.path;
          initialize = true;
          paths = [ "/var/backup/forgejo" ];

          timerConfig = {
            OnCalendar = "02:00";
            Persistent = true;
            RandomizedDelaySec = "2h";
          };

          pruneOpts = [
            "--keep-daily 7"
            "--keep-weekly 4"
            "--keep-monthly 12"
            "--keep-yearly 15"
          ];

          checkOpts = [ "--with-cache" ];
        };

        security.acme = {
          acceptTerms = true;
          defaults.email = "acme" + "@" + "mail" + ".paulfriedrich." + "me";
          defaults.dnsProvider = "cloudflare";
          defaults.dnsResolver = "1.1.1.1:53";
          defaults.environmentFile = config.sops.secrets.acme-credentials.path;
        };

        sops.secrets = {
          acme-credentials = { };
          restic-repo = { };
          restic-password = { };
        };

        system.stateVersion = "26.05";
      };
  };
}
