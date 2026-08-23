{ inputs, lib, ... }:
{
  flake-file.inputs = {
    nix-gaming.url = "github:fufexan/nix-gaming";
  };

  den.aspects.pipewire = {
    nixos =
      { pkgs, ... }:
      {
        imports = [
          inputs.nix-gaming.nixosModules.pipewireLowLatency
        ];

        security.rtkit.enable = true;

        services.pipewire = {
          enable = true;
          alsa.enable = true;
          pulse.enable = true;
          jack.enable = true;

          lowLatency = {
            enable = true;
          };

          extraConfig.pipewire."92-amplified-microphone" = {
            "context.modules" = [
              {
                name = "libpipewire-module-filter-chain";
                args = {
                  "node.description" = "Amplified Microphone";
                  "media.name" = "Amplified Microphone";

                  "filter.graph" = {
                    nodes = [
                      {
                        type = "builtin";
                        name = "gain";
                        label = "linear";
                        control = {
                          Mult = 39.81071706; # +32 dB
                          Add = 0.0;
                        };
                      }
                    ];
                  };

                  "capture.props" = {
                    "node.name" = "capture.amplified_microphone";
                    "node.passive" = true;
                    "target.object" = "alsa_input.usb-Universal_Audio_Volt_1-00.HiFi__Mic__source";
                  };

                  "playback.props" = {
                    "node.name" = "amplified_microphone";
                    "node.description" = "Amplified Microphone";
                    "media.class" = "Audio/Source";
                    "priority.session" = 2200;
                  };
                };
              }
            ];
          };
        };

        environment.systemPackages = with pkgs; [
          qpwgraph
        ];
      };
  };
}
