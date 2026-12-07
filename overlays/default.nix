{ flake, ... }:
let
  inherit (flake) inputs;
  inherit (inputs) self;

  packages = self + /packages;
in
self: prev: {
  infisical = prev.callPackage "${packages}/infisical" { };
  sunspecModbusServer = prev.callPackage "${packages}/sunspec-modbus-server" { };
}
