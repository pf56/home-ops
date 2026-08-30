{ ... }:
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
    nft-dns = final.callPackage ../packages/nft-dns { };
    openscad-honeycomb = final.callPackage ../packages/openscad-honeycomb { };
    openscad-libs = final.callPackage ../packages/openscad-libs { };
    openscad-round-anything = final.callPackage ../packages/openscad-round-anything { };
    tailscale-cgnat = final.callPackage ../packages/tailscale-cgnat { };
    wow-recorder-linuxwayland = final.callPackage ../packages/wow-recorder-linuxwayland { };
    yubikey-touch-detector = prev.yubikey-touch-detector.overrideAttrs (old: {
      src = prev.fetchFromGitHub {
        owner = "max-baz";
        repo = "yubikey-touch-detector";
        rev = "f3a228bcac547ae4b5755ad97c3a73ef986d313c";
        hash = "sha256-fBdK0cSGJa9xDnWOsK/Qj5OwnyHkj471oJaCsQjENqw=";
      };
      vendorHash = "sha256-SRLhlR8qFx+cvJtWXfInE6xm/RfV4A/zfZK20esLbro=";
    });
  };
}
