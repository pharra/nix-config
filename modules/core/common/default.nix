{
  config,
  lib,
  pkgs,
  username,
  ...
}:
with lib; let
  cfg = config.services.pharra.common;
in {
  imports = [./user.nix];
  options = {
    services.pharra.common = {
      enable = mkEnableOption "core server configuration";
    };
  };

  config = mkIf cfg.enable {
    ###################################################################################
    #
    #  NixOS's core configuration suitable for all my machines
    #
    ###################################################################################

    # for nix server, we do not need to keep too much generations
    boot.loader.systemd-boot.configurationLimit = lib.mkDefault 10;
    # boot.loader.grub.configurationLimit = 10;

    # 所有实体机共用：引导 / NetworkManager / libvirt / 用户组
    # （原来在 dot、gs65、zed、homelab 四个 host 文件里各写一遍）
    boot.loader = {
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot/efi"; # ← use the same mount point here.
      };
      # mkDefault：没有磁盘/ESP 的机器可以关掉它
      systemd-boot.enable = lib.mkDefault true;
    };
    networking.networkmanager.enable = true;
    services.pharra = {
      # mkDefault：内存机器这类不需要虚拟化的机器可以关掉
      libvirt.enable = lib.mkDefault true;
      user-group.enable = true;
    };

    # mkDefault：内存机器这类不需要跑异构二进制的机器可以清空
    boot.binfmt.emulatedSystems = lib.mkDefault (builtins.filter (p: p != pkgs.stdenv.hostPlatform.system) ["aarch64-linux" "x86_64-linux"]);

    # fix amdgpu flicker issue
    boot.kernelPackages = lib.mkOverride 1400 pkgs.linuxPackages_6_18;

    # supported fil systems, so we can mount any removable disks with these filesystems
    boot.supportedFilesystems = [
      "ext4"
      "btrfs"
      "xfs"
      "zfs"
      "ntfs"
      "fat"
      "vfat"
      "exfat"
      "cifs" # mount windows share
    ];

    # The primary use case is to ensure when using ZFS that a pool isn't imported accidentally on a wrong machine.
    networking.hostId = lib.mkDefault (lib.toLower (lib.substring 0 8 (builtins.hashString "sha256" "${config.networking.hostName}")));

    # mkDefault：不跑在真实硬件上的机器可以关掉，省下 ~900 MB
    hardware.enableRedistributableFirmware = lib.mkDefault true;
    # do garbage collection weekly to keep disk usage low
    nix.gc = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault "weekly";
      options = lib.mkDefault "--delete-older-than 7d";
    };

    # Manual optimise storage: nix-store --optimise
    # https://nixos.org/manual/nix/stable/command-ref/conf-file.html#conf-auto-optimise-store
    nix.settings.auto-optimise-store = true;

    # enable flakes globally
    nix.settings.experimental-features = ["nix-command" "flakes"];

    # Allow unfree packages
    nixpkgs.config.allowUnfree = lib.mkDefault true;

    # Set your time zone.
    time.timeZone = "Asia/Shanghai";

    # Select internationalisation properties.
    i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

    i18n.extraLocaleSettings = lib.mkDefault {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };

    # Or disable the firewall altogether.
    networking.firewall.enable = lib.mkDefault false;
    networking.nftables.enable = true;

    systemd.services.systemd-udev-settle.enable = false;

    # Enable the OpenSSH daemon.
    services.openssh = {
      enable = true;
      ports = [22];
      settings = {
        X11Forwarding = true;
        PermitRootLogin = "prohibit-password"; # disable root login
        PasswordAuthentication = true; # enable password login
      };
      openFirewall = true;
    };

    programs.ssh = {
      extraConfig = "
      Host github.com
        Hostname ssh.github.com
        Port 443
        User git
    ";
    };

    # List packages installed in system profile. To search, run:
    # $ nix search wget
    environment.systemPackages = with pkgs; [
      nmap
      wget
      curl
      lshw
      git # used by nix flakes
      git-lfs # used by huggingface models
      fastfetch
      pv
      pciutils # lspci
      usbutils # lsusb
      nvme-cli # nvme tools
      rclone
      bc
      nh
      jq
      unzip

      # dev tools
      python314
    ];

    security.pam.loginLimits = [
      {
        domain = "*";
        item = "memlock";
        type = "soft";
        value = "unlimited";
      }
      {
        domain = "*";
        item = "memlock";
        type = "hard";
        value = "unlimited";
      }
      {
        domain = "root";
        item = "memlock";
        type = "soft";
        value = "unlimited";
      }
      {
        domain = "root";
        item = "memlock";
        type = "hard";
        value = "unlimited";
      }
    ];

    networking.timeServers = ["ntp.aliyun.com"];

    # 注意：这是**系统内**的 substituter 列表；flake.nix 的 nixConfig 是另一份（给 flake/CI 首次
    # fetch 用，故意不同：那边含官方 cache.nixos.org，这边多一个 ustc 镜像）。别把两份合并成一份。
    nix.settings = {
      substituters = [
        # replace official cache with a mirror located in China
        # "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
        "https://cache.nixos.org"
        "https://nixpkgs-cache.cachix.org"
        "https://nix-community.cachix.org"
        "https://denial.cachix.org"
        "https://cache.lantian.pub/lantian"
      ];

      trusted-public-keys = [
        # "nix:TIuZSOR7smXF/Jz1UKnvY5TW+NvklDypmDEg57QYU08="
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nixpkgs-cache.cachix.org-1:7wZaApmfSKiDpxKAxwd+dExeWFMbilDnOgIqAdDh3T4="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "denial.cachix.org-1:wd8YTnvPmugFrtdMJWtR1XdVknR3/g2nmBJkT+vAruo="
        "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      ];
    };

    environment.sessionVariables = {
      TERM = "xterm-256color";
      DELTA_PAGER = "less -R";
    };

    # 所有机器共用的用户包
    hjem.extraModules = [
      ({config, ...}:
        mkIf (config.user == username) {
          packages = with pkgs; [
            btop
            libnotify
            wireguard-tools
            strace
            ltrace
            lsof
            sysstat
            lm_sensors
            ethtool
            dmidecode
            fio
            dnsutils
            screen
          ];
        })
    ];
  };
}
