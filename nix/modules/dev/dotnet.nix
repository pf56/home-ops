{ lib, ... }:
{
  den.aspects.dotnet = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          dotnet-sdk_10
          jetbrains-toolbox
          omnisharp-roslyn
        ];
      };
  };
}
