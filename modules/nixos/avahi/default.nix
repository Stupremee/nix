{
  config,
  lib,
  ...
}:
let
  cfg = config.my.avahi;
in
{
  options.my.avahi = with lib; {
    enable = mkEnableOption "Enable Avahi m-DNS discovery";
  };

  config = lib.mkIf cfg.enable {
    services.avahi = {
      enable = true;

      openFirewall = true;
      nssmdns4 = true;

      settings = {
        server = {
          use-ipv4 = true;
          use-ipv6 = true;
        };
        publish.disable-publishing = true;
      };
    };
  };
}
