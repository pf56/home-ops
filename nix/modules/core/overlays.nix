{ inputs, lib, ... }:
{
  flake.overlays = import ../../overlays {
    inherit inputs;
    inherit lib;
  };
}
