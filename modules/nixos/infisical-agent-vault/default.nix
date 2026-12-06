{
  lib,
  pkgs,
  config,
  ...
}:
with lib;
let
  cfg = config.my.infisical-agent-vault;
  stateRoot = "/var/lib/infisical-agent-vault";
  serviceUser = "infisical-agent-vault";
in
{
  options.my.infisical-agent-vault = {
    enable = mkEnableOption "Infisical Agent Vault proxy instances";

    package = mkOption {
      type = types.package;
      default = pkgs.infisical;
      description = "Infisical CLI package providing `agent-vault proxy`.";
    };

    domain = mkOption {
      type = types.str;
      default = "https://eu.infisical.com";
      description = "Infisical instance URL passed to `--domain`.";
    };

    listenHost = mkOption {
      type = types.nullOr types.str;
      default = "127.0.0.1";
      description = "Listen host for the HTTP proxy. Set to null to bind all interfaces (e.g. for tailscale0).";
    };

    instances = mkOption {
      default = { };
      description = "Named Agent Vault proxy instances (one per Infisical project).";
      type = types.attrsOf (
        types.submodule (
          { name, ... }:
          {
            options = {
              port = mkOption {
                type = types.port;
                default = 17323;
                description = "TCP port for this proxy instance.";
              };

              listenHost = mkOption {
                type = types.nullOr types.str;
                default = cfg.listenHost;
                description = "Per-instance listen host override.";
              };

              domain = mkOption {
                type = types.str;
                default = cfg.domain;
                description = "Per-instance Infisical domain override.";
              };

              rekeyFile = mkOption {
                type = types.path;
                description = "Age-encrypted env file containing INFISICAL_AGENT_VAULT_PROXY_TOKEN=...";
              };
            };
          }
        )
      );
    };
  };

  config = mkIf (cfg.enable && cfg.instances != { }) {
    users.users.${serviceUser} = {
      isSystemUser = true;
      group = serviceUser;
      home = stateRoot;
    };
    users.groups.${serviceUser} = { };

    my.persist.directories = [
      {
        directory = stateRoot;
        user = serviceUser;
        group = serviceUser;
        mode = "0700";
      }
    ];

    age.secrets = mapAttrs' (
      name: inst:
      nameValuePair "infisical-agent-vault-${name}.env" {
        inherit (inst) rekeyFile;
        owner = "root";
        group = "root";
        mode = "0400";
      }
    ) cfg.instances;

    systemd.services = mapAttrs' (
      name: inst:
      let
        secretName = "infisical-agent-vault-${name}.env";
        args = [
          (getExe cfg.package)
          "agent-vault"
          "proxy"
          "--domain"
          inst.domain
          "--port"
          (toString inst.port)
          "--data-dir"
          "${stateRoot}/${name}"
        ]
        ++ optionals (inst.listenHost != null) [
          "--listen-host"
          inst.listenHost
        ];
      in
      nameValuePair "infisical-agent-vault-${name}" {
        description = "Infisical Agent Vault proxy (${name})";
        after = [
          "network-online.target"
          "tailscaled.service"
        ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];

        environment = {
          INFISICAL_DISABLE_TELEMETRY = "1";
        };

        serviceConfig = {
          User = serviceUser;
          Group = serviceUser;
          EnvironmentFile = config.age.secrets.${secretName}.path;
          StateDirectory = "infisical-agent-vault/${name}";
          StateDirectoryMode = "0700";
          ExecStart = escapeShellArgs args;
          Restart = "always";
          RestartSec = "5s";

          NoNewPrivileges = true;
          PrivateTmp = true;
          ProtectSystem = "strict";
          ProtectHome = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          ProtectControlGroups = true;
          RestrictSUIDSGID = true;
          LockPersonality = true;
        };
      }
    ) cfg.instances;
  };
}
