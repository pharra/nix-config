# 独立构建/部署配置（显式表）：一行一个 flake 配置；同一 host 可有不同启动方案。
# 加配置 = 建 hosts/<name>/ + 这里加一条；换桌面 = 改这里的 desktop 一行。
#
# 这个文件只放数据：name / system / desktop / hostname（部署地址）/ nixos-modules / specialArgs。
# 装配逻辑在 lib/default.nix；desktop 的可选值与含义见 lib/variants.nix。
{mkGuestSystem}: [
  # azure 云主机（同一份配置，两个架构）
  {
    name = "azure";
    system = "x86_64-linux";
    desktop = "base";
    nixos-modules = [./azure];

    # 域名：azure/azure_arm 是"一份配置、多个实例"，实例之间只有域名不同，所以这里留空，
    # 实际值由每个实例自己提供（/root/domain）。确实要把某个实例钉死在这一份配置里时，才填这里。
    specialArgs = {
      domain = "";
    };
  }

  {
    name = "azure_arm";
    system = "aarch64-linux";
    desktop = "base";
    nixos-modules = [./azure];

    # 域名：azure/azure_arm 是"一份配置、多个实例"，实例之间只有域名不同，所以这里留空，
    # 实际值由每个实例自己提供（/root/domain）。确实要把某个实例钉死在这一份配置里时，才填这里。
    specialArgs = {
      domain = "";
    };
  }

  # MSI GF65（hostname 是 nix65）
  {
    name = "gs65";
    system = "x86_64-linux";
    desktop = "kde";
    nixos-modules = [./gs65];
  }

  # 主力台式机
  {
    name = "zed";
    system = "x86_64-linux";
    desktop = "kde";
    nixos-modules = [
      ./zed
    ];
  }

  # 同一台 zed，但由 host-specific 模块选择 NVMF + iSCSI 网络启动
  {
    name = "zed_net";
    system = "x86_64-linux";
    desktop = "denial";
    hostname = "zed";
    nixos-modules = [
      ./zed
      ./zed/network-boot/nvmf-root.nix
      ./zed/network-boot/iscsi-root.nix
    ];
  }

  # 服务器
  {
    name = "homelab";
    system = "x86_64-linux";
    desktop = "base";
    nixos-modules = [
      ./homelab
    ];
    specialArgs = {
      # 生成由 homelab 提供网络启动的系统
      inherit mkGuestSystem;
    };
  }

  # bare
  {
    name = "bare";
    system = "x86_64-linux";
    desktop = "base";
    nixos-modules = [
      ./bare
    ];
  }

  # denial example
  {
    name = "denial_example";
    system = "x86_64-linux";
    desktop = "base";
    nixos-modules = [
      {
        services.pharra.user-group.enable = true;
        services.pharra.denial.enable = true;
        fileSystems."/" = {
          device = "/dev/disk/by-label/nixos";
          fsType = "ext4";
        };
        boot.loader.grub.device = "/dev/disk/by-label/boot";
      }
    ];
  }

  # mandara example
  {
    name = "mandara_example";
    system = "x86_64-linux";
    desktop = "base";
    nixos-modules = [
      {
        services.pharra.user-group.enable = true;
        services.pharra.mandara.enable = true;
        fileSystems."/" = {
          device = "/dev/disk/by-label/nixos";
          fsType = "ext4";
        };
        boot.loader.grub.device = "/dev/disk/by-label/boot";
      }
    ];
  }
]
