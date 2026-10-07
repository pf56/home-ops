{ inputs, lib, ... }:
{
  flake-file.inputs = {
    nix-gaming.url = "github:fufexan/nix-gaming";
  };

  den.aspects.pipewire = {
    nixos =
      { pkgs, ... }:
      let
        voltSource = "alsa_input.usb-Universal_Audio_Volt_1_23212036052719-00.analog-stereo";
      in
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
          extraLv2Packages = [ pkgs.lsp-plugins ];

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
                    "node.dont-move" = true; # Prevent default-source changes from overriding target.object
                    "target.object" = voltSource;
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

          extraConfig.pipewire."93-voice-chat-microphone" = {
            "context.modules" = [
              {
                name = "libpipewire-module-filter-chain";
                args = {
                  "node.description" = "Voice Chat Microphone";
                  "media.name" = "Voice Chat Microphone";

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
                      {
                        type = "ladspa";
                        name = "rnnoise";
                        plugin = "${pkgs.rnnoise-plugin}/lib/ladspa/librnnoise_ladspa.so";
                        label = "noise_suppressor_mono";
                        control."VAD Threshold (%)" = 0.0; # Disable VAD gating
                      }
                      {
                        type = "lv2";
                        name = "gate";
                        plugin = "http://lsp-plug.in/plugins/lv2/gate_mono";
                        control = {
                          enabled = 1;
                          sci = 0; # Sidechain source: internal
                          scm = 1; # Sidechain analysis mode: RMS
                          sla = 15.0; # Sidechain lookahead in ms
                          scr = 10.0; # Sidechain reactivity in ms
                          scp = 1.0; # Sidechain preamp gain
                          gh = 1; # Enable hysteresis
                          gt = 0.1; # Curve threshold: -20 dB
                          gz = 0.56234133; # Curve zone: -5 dB
                          ht = 0.70794578; # Hysteresis threshold: -3 dB
                          hz = 0.79432823; # Hysteresis zone: -2 dB
                          at = 1.0; # Attack in ms
                          rt = 200.0; # Release in ms
                          gr = 0.00025119; # Closed-gate reduction: -72 dB
                          mk = 1.0; # Makeup gain
                          cdr = 0.00009988; # Dry gain: -80.01 dB
                          cwt = 0.89125094; # Wet gain: -1 dB
                        };
                      }
                      /*
                        {
                          type = "lv2";
                          name = "limiter";
                          plugin = "http://lsp-plug.in/plugins/lv2/limiter_mono";
                          control = {
                            enabled = 1;
                            alr = 0; # Disable automatic level regulation
                            mode = 1; # Herm Wide
                            th = 0.89125094; # Threshold: -1 dB
                            boost = 0; # Disable gain boost
                            lk = 5.0; # Lookahead in ms
                            at = 1.0; # Attack in ms
                            rt = 5.0; # Release in ms
                            ovs = 0; # Oversampling: none
                            dith = 6; # Dithering: 16 bit
                            extsc = 0; # Sidechain source: internal
                            smooth = -5.0; # Knee smoothing in dB
                          };
                        }
                      */
                    ];

                    links = [
                      {
                        output = "gain:Out";
                        input = "rnnoise:Input";
                      }
                      {
                        output = "rnnoise:Output";
                        input = "gate:in";
                      }
                      /*
                        {
                          output = "gate:out";
                          input = "limiter:in";
                        }
                      */
                    ];
                  };

                  "capture.props" = {
                    "node.name" = "capture.voice_chat_microphone";
                    "node.passive" = true;
                    "node.dont-move" = true; # Prevent default-source changes from overriding target.object
                    "target.object" = voltSource;
                  };

                  "playback.props" = {
                    "node.name" = "voice_chat_microphone";
                    "node.description" = "Voice Chat Microphone";
                    "media.class" = "Audio/Source";
                    "priority.session" = 2100;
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
