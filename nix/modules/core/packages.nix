{ den, lib, ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      packages = {
        nft-dns = pkgs.callPackage ../../packages/nft-dns { };
        wow-recorder-linuxwayland = pkgs.callPackage ../../packages/wow-recorder-linuxwayland { };
      };
    };
}
