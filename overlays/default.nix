{ flake, ... }:
let
  inherit (flake) inputs;
  inherit (inputs) self;

  packages = self + /packages;
in
self: prev: {
  sunspecModbusServer = prev.callPackage "${packages}/sunspec-modbus-server" { };
}
