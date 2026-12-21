{ lib, den, ... }:
{
  den.schema.host = {
    isStrict = true;

    includes = [
      den.batteries.user-aspects
      den.batteries.mutual-provider
    ];

    options.role = lib.mkOption {
      type = lib.types.enum [
        "desktop"
        "server"
      ];
    };
  };

  den.schema.user = {
    isStrict = true;
  };

  den.schema.home = {
    isStrict = true;
  };
}
