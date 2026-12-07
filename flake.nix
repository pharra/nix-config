{
  description = "NixOS configuration of pharra - multi-host, multi-desktop-variant flake";

  ##################################################################################################################
  #
  # Want to know Nix in details? Looking for a beginner-friendly tutorial?
  # Check out https://github.com/ryan4yin/nixos-and-flakes-book !
  #
  ##################################################################################################################

  # the nixConfig here only affects the flake itself, not the system configuration!
  # 系统内的 substituter 列表在 modules/core/common 里，两份故意不完全相同，别合并。
  nixConfig = {
    experimental-features = ["nix-command" "flakes"];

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

  # This is the standard format for flake.nix. `inputs` are the dependencies of the flake,
  # Each item in `inputs` will be passed as a parameter to the `outputs` function after being pulled and built.
  inputs = {
    # There are many ways to reference flake inputs. The most widely used is github:owner/name/reference,
    # which represents the GitHub repository URL + branch/commit-id/tag.

    # Official NixOS package source, using nixos's stable branch by default
    # nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # hjem, used for managing user $HOME configuration
    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 替代 impermanence：声明式管理 tmpfs 根上的非易失状态
    preservation = {
      url = "github:nix-community/preservation";
    };

    nix-flatpak = {
      url = "github:gmodena/nix-flatpak";
    };

    NixVirt = {
      url = "github:AshleyYakeley/NixVirt";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixinate = {
      url = "github:matthewcroughan/nixinate";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dms-plugin-registry = {
      url = "github:AvengeMedia/dms-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri-glass = {
      url = "github:zaroutt/Niri-glass";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-cachyos-kernel = {
      url = "github:xddxdd/nix-cachyos-kernel";
    };

    denial = {
      url = "github:denialwm/denial";
    };

    waydroid-nvidia-nix = {
      url = "github:yigexuanmu/waydroid-nvidia-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    babry = {
      url = "github:kregonia/babry";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    droidloom = {
      url = "github:pharra/droidloom-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zed-launcher = {
      url = "github:pharra/zed-launcher";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    guesthouse = {
      url = "github:ruxnhq/guesthouse";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # The `outputs` function will return all the build results of the flake.
  # A flake can have many use cases and different types of outputs,
  # parameters in `outputs` are defined in `inputs` and can be referenced by their names.
  # However, `self` is an exception, this special parameter points to the `outputs` itself (self-reference)
  # The `@` syntax here is used to alias the attribute set of the inputs's parameter, making it convenient to use inside the function.
  outputs = inputs @ {
    self,
    nixpkgs,
    nixinate,
    ...
  }: let
    username = "wf";
    allSystems = ["x86_64-linux" "aarch64-linux"];

    forAllSystems = f: nixpkgs.lib.genAttrs allSystems f;
    legacyPackages = forAllSystems (system:
      import ./default.nix {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
      });

    # 装配逻辑在 lib/，机器清单在 hosts/machines.nix（一台机器一个配置）
    ctx = import ./lib {inherit inputs username;};
    inherit (ctx) nixosConfigurations;
  in {
    inherit nixosConfigurations legacyPackages;

    apps = forAllSystems (system: (nixinate.nixinate.${system} self).nixinate);

    packages = {
      "aarch64-linux" = {
        azure-arm = nixosConfigurations.azure_arm.config.system.build.azureImage;
      };
      "x86_64-linux" = {
        azure-x64 = nixosConfigurations.azure.config.system.build.azureImage;
      };
    };

    # format the nix code in this flake
    # alejandra is a nix formatter with a beautiful output
    formatter = nixpkgs.lib.genAttrs allSystems (
      system:
        nixpkgs.legacyPackages.${system}.alejandra
    );
  };
}
