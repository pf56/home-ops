{ den, ... }:
{
  den.aspects.pizza = {
    includes = [
      den.aspects.bootable
      den.aspects.backup
      den.aspects.common
      den.aspects.amd-gpu
      den.aspects.appimage
      den.aspects.gaming
      den.aspects.gpu-screen-recorder
      den.aspects.greetd
      den.aspects.niri
      den.aspects.noctalia
      den.aspects.nvme-rs
      den.aspects.openrgb
      den.aspects.obs
      den.aspects.pipewire
      den.aspects.podman
      den.aspects.scx
      den.aspects.stylix
      den.aspects.vfio
      den.aspects.wireshark
      den.aspects.yubikey
    ];

    nixos =
      { pkgs, config, ... }:
      {
        imports = [
          ./_hardware-configuration.nix
        ];

        boot.supportedFilesystems = [ "bcachefs" ];
        boot.kernelPackages = pkgs.linuxPackages_latest;
        boot.kernelParams = [ "split_lock_detect=off" ];

        # general stuff
        networking.hostName = "pizza";
        networking.hostId = "f96dc527";

        hardware = {
          enableAllFirmware = true;
          wooting.enable = true;
        };

        programs.nix-ld = {
          enable = true;
          libraries = with pkgs; [
            icu
          ];
        };

        security.pki.certificates = [
          ''
            ASP.NET Core Developer Certificate
            =========
            -----BEGIN CERTIFICATE-----
            MIID0jCCArqgAwIBAgIITidzhX1Id7IwDQYJKoZIhvcNAQELBQAwFDESMBAGA1UE
            AxMJbG9jYWxob3N0MB4XDTI2MDcyODIwNDAyN1oXDTI3MDcyODIwNDAyN1owFDES
            MBAGA1UEAxMJbG9jYWxob3N0MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKC
            AQEAvhAjh2a16pVrdslUifEKLTalDcHWQrowO/IoWtkYZSigYaFeR9Hx/ZBDyBC3
            y64l1oFGPxDmCfJa+Cbz79k2gu+zEP6AGUJrGQIN4fuOflngt4U8vFEbexodCRka
            6WZOosbtIzOY3BZxAaPfNrllu+/BW3r8VTfLd9Ke5610uhcGhLK6ESUWVJ6JQAiZ
            DBuHddd9vskrmOFnQhjduj4WHJAb0jV5NvKI9/jcxVzoOgfyVkZ/xLICyJoEroP6
            VmOd1be3bR4j3LhDrgHE6h9dqVW6WdvgXyED9N4gtndKx1aOtCFqKYaPQEcaJMJN
            JtJx4VRgKO7f/v8Krb9h6BA/JwIDAQABo4IBJjCCASIwDAYDVR0TAQH/BAIwADAO
            BgNVHQ8BAf8EBAMCBaAwFgYDVR0lAQH/BAwwCgYIKwYBBQUHAwEwgYAGA1UdEQEB
            /wR2MHSCCWxvY2FsaG9zdIIPKi5kZXYubG9jYWxob3N0gg4qLmRldi5pbnRlcm5h
            bIIUaG9zdC5kb2NrZXIuaW50ZXJuYWyCGGhvc3QuY29udGFpbmVycy5pbnRlcm5h
            bIcEfwAAAYcQAAAAAAAAAAAAAAAAAAAAATAPBgorBgEEAYI3VAEBBAEGMCkGA1Ud
            DgQiBCAuUXakt61+V86i3PoyeDC14+VhEtUru3XL5VJXA+1WWzArBgNVHSMEJDAi
            gCAuUXakt61+V86i3PoyeDC14+VhEtUru3XL5VJXA+1WWzANBgkqhkiG9w0BAQsF
            AAOCAQEAksLBp6QD3T0c/zQ6LqWJGqN2z+MTuwuBFVUEFy6JWn+5ALCfZBVZ+uZl
            s5Kc97aZ3HvLm+duAz/ssWcwVYeEie7PX2+5oYVJGZZnY+TXxCMIRpX+OR2DwjpK
            wO86K1+lCIBGMW6ksZ7mvKk1O3GOglOix3HSWfsPU0DCzmcqgIqsCcJdzsa8cexN
            10vhcgOJwYZQDvBt/qmUWuGW24+gFCkvmrhuLGZAfitBuvU6weL6S9Ig7V7coW7C
            MOAEF2rx/dwF59ruYdy0kKTrTN5yoHX97a9EHoJ6+/8jMNeIsdUjXjAYD09USmff
            lKVp8zMgkIuBO2RoX/iZouV1g7/UDg==
            -----END CERTIFICATE-----
          ''
        ];

        sops = {
          age = {
            keyFile = "/var/lib/sops-nix/key.txt";
            generateKey = true;
          };
        };

        system.stateVersion = "24.11";
      };

    provides.to-users.homeManager =
      { pkgs, ... }:
      {
        # home.packages = [ pkgs.vim ];
      };
  };
}
