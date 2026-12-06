{
  lib,
  pkgs,
  config,
  ...
}:
with lib;
let
  cfg = config.my.agent-host;
  uid = toString config.users.users.${config.my.user.mainUser}.uid;
in
{
  options.my.agent-host = {
    enable = mkEnableOption "the setup for hosts that run AI coding agents (t3code and friends) as the main user";

    # Percentages of physical RAM. Raise them only where the system services outside the budget
    # fit in what is left.
    memoryHigh = mkOption {
      type = types.str;
      default = "75%";
      description = "MemoryHigh= of the main user's systemd instance";
    };

    memoryMax = mkOption {
      type = types.str;
      default = "85%";
      description = "MemoryMax= of the main user's systemd instance";
    };
  };

  config = mkIf cfg.enable {
    # Agents install prebuilt binaries (Playwright browsers, Electron, language servers) that
    # expect an FHS system.
    programs.nix-ld = {
      enable = true;

      libraries = with pkgs; [
        alsa-lib
        atk
        at-spi2-core
        cairo
        cups
        dbus
        expat
        fontconfig
        freetype
        glib
        gtk3
        libdrm
        libgbm
        libxkbcommon
        mesa
        nspr
        nss
        pango
        systemd

        libx11
        libxcomposite
        libxdamage
        libxext
        libxfixes
        libxrandr
        libxcb
      ];
    };

    environment.etc."ssl/cert.pem".source = "/etc/ssl/certs/ca-certificates.crt";

    # 1Password CLI (`op`), installed through the module for its setgid wrapper
    programs._1password.enable = true;

    # Allow the main user to run tailscale commands without sudo
    services.tailscale.extraSetFlags = [ "--operator=${config.my.user.mainUser}" ];

    home-manager = {
      backupFileExtension = "hm-backup";
      users.${config.my.user.mainUser}.my.agent-host.enable = true;
    };

    # Start the main user's systemd instance at boot and keep it after logout, so t3code
    # runs without an open session
    users.users.${config.my.user.mainUser}.linger = true;

    # Runaway agents and dev servers must never lock us out. Everything the main user's systemd
    # instance runs (t3code, agents, and all their children) shares one budget, while
    # tailscaled, sshd and interactive SSH sessions stay outside it. Test with
    # `systemd-run --user stress-ng --vm 8 --vm-bytes 100% --cpu 16`, then SSH in.
    systemd.services."user@${uid}" = {
      overrideStrategy = "asDropin";
      serviceConfig = {
        MemoryHigh = cfg.memoryHigh;
        # OOM kills happen inside the budget instead of system-wide
        MemoryMax = cfg.memoryMax;
        # No swap cap: a full cap leaves only page cache to reclaim, which thrashes the disk
        # Lose to system services and SSH sessions under contention, use everything when idle
        CPUWeight = 20;
        IOWeight = 20;
        TasksMax = 8192;
        # Mirrors `t3 service protect`: the kernel reclaims from agents before the t3code server.
        # MemoryLow only takes effect when every ancestor slice grants it too.
        MemoryLow = "2G";
        # Sets the floor the user manager can lower t3code.service to
        OOMScoreAdjust = -900;
      };
    };
    systemd.slices.user.sliceConfig.MemoryLow = "2G";
    systemd.slices."user-${uid}" = {
      overrideStrategy = "asDropin";
      sliceConfig.MemoryLow = "2G";
    };

    # When the kernel OOM-kills one runaway child, keep its service (t3code) running instead
    # of stopping it. Everything else the user manager starts is a preferred OOM victim.
    systemd.user.settings.Manager = {
      DefaultOOMPolicy = "continue";
      DefaultOOMScoreAdjust = 200;
    };
    systemd.user.slices.app = {
      overrideStrategy = "asDropin";
      sliceConfig.MemoryLow = "1536M";
    };
    systemd.user.units."init.scope" = {
      overrideStrategy = "asDropin";
      text = ''
        [Scope]
        MemoryLow=256M
      '';
    };
    # t3code installs its own unit in ~/.config, so this only adds a drop-in. Raw text because
    # systemd.user.services would also set PATH and hide the one from environment.d.
    systemd.user.units."t3code.service" = {
      overrideStrategy = "asDropin";
      text = ''
        [Service]
        OOMScoreAdjust=-900
      '';
    };

    # systemd-oomd kills whole leaf cgroups. Below this slice those are single agents, terminals
    # and preview browsers (t3code-*.scope); t3code.service sits outside it and is never a
    # candidate. Defined in /etc rather than through Home Manager because switch-to-configuration
    # never restarts slices, and restarting this one would kill every agent.
    systemd.oomd.enable = true;
    systemd.user.slices.app-t3code-agents.sliceConfig = {
      ManagedOOMMemoryPressure = "kill";
      ManagedOOMMemoryPressureLimit = "40%";
      ManagedOOMMemoryPressureDurationSec = "20s";
      # Fires when RAM and swap are both more than 90% used
      ManagedOOMSwap = "kill";
    };

    # Compressed swap cache in front of the swapfile. Unlike zram, its pool is charged to the
    # cgroup that swapped, so it stays inside the budget above, and only cold pages reach the
    # (encrypted) disk.
    boot.kernelParams = [
      "zswap.enabled=1"
      "zswap.shrinker_enabled=1"
    ];

    # Keep the way in responsive: system services' memory is never reclaimed or swapped out for
    # the budget above, and tailscaled is never chosen by the OOM killer
    systemd.slices.system.sliceConfig.MemoryMin = "2G";
    systemd.services.tailscaled.serviceConfig.OOMScoreAdjust = -1000;
  };
}
