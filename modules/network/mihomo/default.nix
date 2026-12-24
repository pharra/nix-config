{
  lib,
  config,
  pkgs,
  ...
}: let
  inherit (lib) mkOption types;
  format = pkgs.formats.yaml {};
  cfg = config.services.mihomo.config;
in {
  imports = [
    ./dns.nix
    ./proxy-groups.nix
    ./proxy-providers.nix
    ./rules.nix
    ./sniffer.nix
    ./tun.nix
  ];

  options.services.mihomo.config = mkOption {
    description = "mihomo(clash-meta) 的配置内容，字段直接对应它的 config.yaml";
    default = {};
    type = types.submodule {
      freeformType = format.type;
      options = {
        tun = {
          enable = mkOption {
            description = "是否开启 tun 模式（默认跟随 services.mihomo.tunMode）";
            default = config.services.mihomo.tunMode;
            type = types.bool;
          };
          device = mkOption {
            description = "tun 设备名";
            default = "utun0";
            type = types.str;
          };
        };
      };
    };
  };

  config = lib.mkIf config.services.mihomo.enable {
    networking.firewall.trustedInterfaces = [cfg.tun.device];
    sops.templates."mihomo-config.yaml".content = builtins.toJSON cfg;
    sops.templates."mihomo-config.yaml".restartUnits = ["mihomo.service"];
    services.mihomo.configFile = config.sops.templates."mihomo-config.yaml".path;

    services.mihomo.tunMode = true;

    services.mihomo.processesInfo = true;

    # 基础 mihomo 配置
    services.mihomo.config = {
      mixed-port = 7154;
      allow-lan = true;
      mode = "rule";
      log-level = "warning";
      ipv6 = false;
      find-process-mode = "always";
      external-controller = "0.0.0.0:9090";
      process-tunnel = true;
      unified-delay = true;
      tcp-concurrent = true;
      secret = "123456";
      profile = {
        store-selected = true;
        store-fake-ip = true;
      };
    };
  };
}
