{ den, ... }:
{
  den.aspects.development = {
    includes = [
      den.aspects.dotnet
      den.aspects.kubernetes
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.bruno
          pkgs.nodejs_24
        ];
      };
  };
}
