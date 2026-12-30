{
  config,
  lib,
  pkgs,
  username,
  ...
}:
with lib;
let
  cfg = config.services.pharra.mandara;
  nixosConfig = config;

  # 合成器启动的应用不继承 systemd 用户服务的环境，Mandara 服务需要
  # 单独注入 fcitx5 变量。
  waylandImEnvironment = {
    XMODIFIERS = "@im=fcitx";
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
  };

  defaultUmbrielConfig = ./umbriel;
in {
  options.services.pharra.mandara = {
    enable = mkEnableOption "Mandara Wayland desktop shell";

    wallpaperBackend = mkOption {
      type = types.enum ["linux-wallpaperengine" "waywallen-layer-shell"];
      default = "waywallen-layer-shell";
      description = "Wallpaper rendering backend used by Mandara.";
    };
  };

  config = mkIf cfg.enable {
    services.pharra.alacritty = {
      enable = true;
      opacity = 0.6;
    };

    services.pharra.waywallen-layer-shell.enable =
      cfg.wallpaperBackend == "waywallen-layer-shell";

    programs.mandara = {
      enable = true;
      greeter.enable = true;
      fonts.enable = true;
    };

    programs.umbriel.enable = true;

    services.displayManager.defaultSession = "umbriel";

    environment.systemPackages = with pkgs;
      [
        # Wayland utilities
        wayland-utils
        wl-clipboard
      ]
      ++ optionals (cfg.wallpaperBackend == "linux-wallpaperengine") [linux-wallpaperengine];

    environment.sessionVariables = {
      "NIXOS_OZONE_WL" = "1";
      "MOZ_ENABLE_WAYLAND" = "1";
      "MOZ_WEBRENDER" = "1";
      "QT_QPA_PLATFORM" = "wayland";

      XMODIFIERS = "@im=fcitx";
      GTK_IM_MODULE = "fcitx";
      QT_IM_MODULE = "fcitx";
    };

    hjem.extraModules = [
      ({config, ...}:
        mkIf (config.user == username) {
          systemd.services.xembed-sni-proxy = {
            wantedBy = ["graphical-session.target"];
            partOf = ["graphical-session.target"];
            after = ["graphical-session.target"];
            serviceConfig = {
              ExecStart = "${pkgs.kdePackages.plasma-workspace}/bin/xembedsniproxy";
              Restart = "on-abort";
            };
          };

          systemd.services.install-mandara-defaults = {
            wantedBy = ["default.target"];
            path = [
              "/run/current-system/sw"
              "/run/wrappers"
            ];
            serviceConfig.Type = "oneshot";
            script = ''
              copy_if_missing_dir() {
                src="$1"
                dst="$2"
                if [ -d "$src" ] && [ ! -e "$dst" ]; then
                  ${pkgs.coreutils}/bin/cp -r "$src" "$dst"
                fi
                if [ -d "$dst" ]; then
                  ${pkgs.coreutils}/bin/chmod -R u+w "$dst"
                fi
              }

              copy_if_missing_dir "${defaultUmbrielConfig}" "$HOME/.config/umbriel"

              if [ ! -e "$HOME/.config/mandara/generated/umbriel.toml" ]; then
                ${lib.getExe nixosConfig.programs.mandara.package} setup --autostart --compositor umbriel || true
              fi
            '';
          };
        })
    ];
  };
}
