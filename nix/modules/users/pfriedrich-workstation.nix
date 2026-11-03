{ den, ... }:
{
  den.aspects.pfriedrich-workstation = {
    includes = [
      den.aspects."3d-printing"
      den.aspects.alacritty
      den.aspects.wofi

      den.aspects.bongocat
      den.aspects.desktop-base
      den.aspects.fuzzel
      den.aspects.jellyfin-mpv-shim
      den.aspects.librewolf
      den.aspects.music
      den.aspects.thunar
      den.aspects.utilities-desktop

      den.aspects.development
      den.aspects.fonts
      den.aspects.ai
      (den.aspects.vim { full = true; })
    ];

    homeManager =
      { pkgs, ... }:
      {
        # force electron to wayland
        home.sessionVariables.NIXOS_OZONE_WL = "1";

        home.packages = with pkgs; [
          bcompare
          (discord.override (old: rec {
            withVencord = true;
          }))
          discover-overlay
          elgato4k-linux
          firefox
          krita
          opentofu
          sops
          terminator
          thunderbird
          trash-cli
          yubikey-manager
          yubikey-touch-detector
        ];
      };
  };
}
