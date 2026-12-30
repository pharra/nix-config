# Shared initrd and stage-2 networking for remote-root modules.
#
# 注意：这是普通 .nix 文件，不在 modules/default.nix 的清单里，所以不会被当成模块加载。
{
  lib,
  pkgs,
}: rec {
  # 选项：initrd 里要拉起的网卡（第一个作为主接口）
  interfaceOption = defaultInterface:
    lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = defaultInterface;
      description = "Network interfaces to bring up in initrd (first entry is used as primary).";
    };

  # 选项：boot.kernelModules / boot.extraKernelParams
  bootOptions = {kernelModulesDefault}: {
    kernelModules = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = kernelModulesDefault;
      description = "Extra initrd kernel modules needed to boot over the network.";
    };

    extraKernelParams = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      description = "Additional kernel parameters.";
    };
  };

  # 选项：network.dhcp
  networkOption = {
    dhcp = lib.mkOption {
      type = lib.types.enum ["ipv4" "ipv6" "yes" "no"];
      default = "ipv4";
      description = "DHCP configuration (ipv4, ipv6, yes, no).";
    };
  };

  # Initrd systemd-networkd: wait for all configured interfaces to become routable.
  initrdNetwork = cfg: {
    enable = true;
    wait-online = {
      anyInterface = lib.mkForce false;
      timeout = 30;
    };
    networks = lib.listToAttrs (map (iface:
        lib.nameValuePair "40-${iface}-initrd" {
          matchConfig.Name = iface;
          networkConfig.DHCP = cfg.network.dhcp;
          linkConfig.RequiredForOnline = "routable";
        })
      (lib.unique cfg.interface));
  };

  # Stage-2 systemd-networkd: retain the initrd addresses.
  stage2Network = cfg:
    lib.listToAttrs (map (iface:
        lib.nameValuePair "40-${iface}" {
          matchConfig.Name = iface;
          networkConfig.KeepConfiguration = "yes";
        })
      (lib.unique cfg.interface));

  # Wait for one storage peer before the root device is mounted.
  ensureNetwork = {peerAddress}: {
    enable = true;
    before = ["network-online.target"];
    wantedBy = ["network-online.target"];
    after = ["nss-lookup.target"];
    unitConfig.DefaultDependencies = "no";
    serviceConfig = {
      Type = "oneshot";
      TimeoutStartSec = 60;
      ExecStart = "${pkgs.bashInteractive}/bin/sh -c 'until ${pkgs.iputils}/bin/ping -c 1 ${peerAddress}; do ${pkgs.coreutils}/bin/sleep 1; done'";
    };
  };

  # Common initrd tools and a single network-root composition point.
  initrdSystemd = {
    extraInitrdBin ? [],
  }: {
    emergencyAccess = true;
    initrdBin =
      [pkgs.iproute2 pkgs.pciutils pkgs.dnsutils pkgs.util-linux pkgs.coreutils pkgs.iputils]
      ++ extraInitrdBin;
  };

  networkRootConfig = {
    cfg,
    peers,
    extraInitrdBin ? [],
    extraKernelModules ? [],
  }: {
    boot.kernelParams = cfg.boot.extraKernelParams;
    boot.initrd = {
      network.flushBeforeStage2 = false;
      kernelModules = lib.mkAfter (cfg.boot.kernelModules ++ extraKernelModules);
      systemd =
        (initrdSystemd {inherit extraInitrdBin;})
        // {
          services = lib.listToAttrs (map (
              peer:
                lib.nameValuePair "ensure-network-${peer.name}" (ensureNetwork {peerAddress = peer.address;})
            )
            peers);
          network = initrdNetwork cfg;
        };
      services.resolved.enable = true;
    };
    systemd.network.networks = stage2Network cfg;
  };
}
