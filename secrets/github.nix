# nix 的 GitHub access token（sops 加密），给 `nix.conf` 用，避免拉私有/限流的 flake 时被限速。
#
# 以前这里靠 `config.networking.hostName == "zed" || "dot" || "homelab"` 判断，
# 结果是"加一台要用 token 的机器，得回来改这个和它无关的文件"。
# 现在改成开关：在 host 里写一行
#     services.pharra.nix-access-token.enable = true;
# 即可，这个文件不用再动。
{
  config,
  lib,
  pkgs,
  username,
  ...
}:
with lib;
let
  cfg = config.services.pharra.nix-access-token;
  tokenFile = config.sops.secrets.nixAccessTokens.path;
in {
  options.services.pharra.nix-access-token = {
    enable = mkEnableOption "nix 的 GitHub access token（解密并 include 进 nix.conf）";
  };

  config = mkIf cfg.enable {
    sops.secrets.nixAccessTokens = {
      mode = "0440";
      # 下面的用户级服务要读这个文件，所以组给用户自己，而不是只有 root 用的 keys 组
      group = username;
      sopsFile = ./github.yaml;
    };

    # 系统的 `!include` 只在 /etc/nix/nix.conf 里生效，用户自己的 ~/.config/nix/nix.conf 享受不到。
    # 每次启动检查一遍：文件不存在或者里面没有 github 的 access token 时，把 token 补进去；
    # 已经有 github token 就完全不碰用户的文件。
    hjem.extraModules = [
      ({config, ...}:
        mkIf (config.user == username) {
          systemd.services.install-github-token = {
            wantedBy = ["default.target"];
            serviceConfig.Type = "oneshot";
            script = ''
              conf="$HOME/.config/nix/nix.conf"

              if [ -f "$conf" ] && ${pkgs.gnugrep}/bin/grep -Eq '^[[:space:]]*access-tokens[[:space:]]*=.*github\.com=' "$conf"; then
                exit 0
              fi

              ${pkgs.coreutils}/bin/mkdir -p "$HOME/.config/nix"

              # secret 里 access-tokens 的值（形如 github.com=xxx），合并进已有同名行时用
              tokens="$(${pkgs.gnugrep}/bin/grep -E '^[[:space:]]*access-tokens[[:space:]]*=' "${tokenFile}" \
                | ${pkgs.gnused}/bin/sed -E 's/^[^=]*=[[:space:]]*//' | ${pkgs.coreutils}/bin/paste -sd ' ')"

              if [ ! -s "$conf" ]; then
                ${pkgs.coreutils}/bin/cat "${tokenFile}" > "$conf"
              elif ${pkgs.gnugrep}/bin/grep -Eq '^[[:space:]]*access-tokens[[:space:]]*=' "$conf"; then
                # 文件里已有别的 host 的 access-tokens：并到同一行，
                # 直接再写一个 access-tokens = ... 会让后者覆盖前者，把原有 token 吃掉
                ${pkgs.gnused}/bin/sed -i -E \
                  "0,/^([[:space:]]*access-tokens[[:space:]]*=[[:space:]]*)/s||\1$tokens |" "$conf"
              else
                ${pkgs.coreutils}/bin/printf '\n' >> "$conf"
                ${pkgs.coreutils}/bin/cat "${tokenFile}" >> "$conf"
              fi

              ${pkgs.coreutils}/bin/chmod 0644 "$conf"
            '';
          };
        })
    ];
  };
}
