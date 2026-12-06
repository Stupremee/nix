{ flake, lib, ... }:
with lib;
{
  # NixOS 26.11 added an upstream services.cliproxyapi module; keep using the
  # custom flake input module from Stupremee/CLIProxyAPI.
  disabledModules = [ "services/misc/cliproxyapi.nix" ];

  # Import modules from all inputs,
  # and all nixosModules, as they need to be
  # enabled separately
  imports =
    with flake.inputs;
    [
      disko.nixosModules.default
      impermanence.nixosModules.default
      agenix.nixosModules.default
      agenix-rekey.nixosModules.default
      cliproxyapi.nixosModules.default
      postbote.nixosModules.default
      rex.nixosModules.default
      lanzaboote.nixosModules.lanzaboote
    ]
    ++ (attrValues (filterAttrs (name: _: name != "default") flake.inputs.self.nixosModules));
}
