# 网络启动宿主侧：配置 iPXE/NFS 与 Pixiecore guest。
# 完整拓扑见 ./network-boot.md（可复用模块的接口见 modules/boot/netboot/README.md）。
{
  lib,
  mkGuestSystem,
  ...
}:
with lib; let
  # 裸机（bare）的 MAC；未登记的客户端不会收到 Pixiecore 引导应答。
  bareMacs = ["58:47:ca:79:85:1c"];
  bareSystem = mkGuestSystem {
    hostModule = ../../hosts/bare;
  };

  zedGuestSystem = mkGuestSystem {
    hostModule = ../zed;
    variant = "kde";
    extraModules = [
      ../zed/network-boot/nfs-root.nix
      ../zed/network-boot/nvmf-root.nix
    ];
  };
in {
  # Enable iPXE host to serve zed guest system via NFS
  services.pharra.ipxe-host = {
    enable = false; # 目前不启用 iPXE host，static-web-server build fails on nixpkgs-unstable (2026-11-09)
    nfs = {
      enable = false;
      guests.zed = {
        system = zedGuestSystem;
        # macs = ["9c:52:f8:8e:dd:d8" "58:47:ca:79:85:1c"];
      };
    };
    iscsi = {
      enable = true;
      items = [
        {
          macs = ["9c:52:f8:8e:dd:d8" "58:47:ca:79:85:1c"];
          name = "zed_net";
          iscsi-target = "iqn.2016-06.io.spdk:zednetefi";
        }
      ];
    };
  };

  # 地址由 dnsmasq 分配；Pixiecore 只为 guests 中登记的 MAC 提供引导信息。
  services.pharra.pixiecore-host = {
    enable = false;
    guests.bare = {
      system = bareSystem;
      macs = bareMacs;
    };
  };

  # 注意：NFS 的导出（exports）不在这里 —— 它由 ZFS 数据集上的 sharenfs 属性提供（手工设置，不在 Nix 里），
  # 所以这里只需要把服务打开。改导出请用 zfs set sharenfs=... 。
  services.nfs = {
    server = {
      enable = true;
      lockdPort = 4001;
      mountdPort = 4002;
      statdPort = 4000;
    };
    settings = {
      nfsd.udp = true;
      nfsd.rdma = true;
    };
  };
}
