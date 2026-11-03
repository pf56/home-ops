{ lib, ... }:
{
  custom-packages = final: prev: {
    discover-overlay = prev.discover-overlay.overrideAttrs (old: {
      src = prev.fetchFromGitHub {
        owner = "trigg";
        repo = "Discover";
        rev = "ccbee7ae965a83f10b4fa8baf111f3cca73d9fc2";
        hash = "sha256-etLG/KInEPqt04ut+OYKthigj4WMOtwa52vliz3ZOcg=";
      };
    });
    elgato4k-linux = final.callPackage ../packages/elgato4k-linux { };
    nft-dns = final.callPackage ../packages/nft-dns { };
    openscad-honeycomb = final.callPackage ../packages/openscad-honeycomb { };
    openscad-libs = final.callPackage ../packages/openscad-libs { };
    openscad-round-anything = final.callPackage ../packages/openscad-round-anything { };
    tailscale-cgnat = final.callPackage ../packages/tailscale-cgnat { };
    wowup-cf = prev.wowup-cf.overrideAttrs (
      _:
      let
        pname = "wowup-cf";
        version = "2.24.0-beta.6";
        src = prev.fetchurl {
          url = "https://github.com/WowUp/WowUp.CF/releases/download/v${version}/WowUp-CF-${version}.AppImage";
          hash = "sha256-TZ5b/DfVkEh9MsrBi2M/0dAPE1Tfd+zzquRXwprtLqQ=";
        };
        appimageContents = prev.appimageTools.extract { inherit pname version src; };
      in
      {
        inherit version src;
        extraInstallCommands = ''
          install -m 444 -D ${appimageContents}/${pname}.desktop -t $out/share/applications
          substituteInPlace $out/share/applications/${pname}.desktop \
            --replace 'Exec=AppRun' 'Exec=${pname}'
          cp -r ${appimageContents}/usr/share/icons $out/share
        '';
      }
    );
    wow-recorder-linuxwayland = final.callPackage ../packages/wow-recorder-linuxwayland { };
  };
}
