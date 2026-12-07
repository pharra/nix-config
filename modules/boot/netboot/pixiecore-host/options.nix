{lib, ...}:
with lib; {
  options.services.pharra.pixiecore-host = {
    enable = mkEnableOption "pixiecore PXE boot server (kernel/initrd over HTTP)";

    apiPort = mkOption {
      type = types.port;
      default = 8081;
      description = "pixiecore 查询机器描述的 API 端口（只监听 127.0.0.1）。";
    };

    httpPort = mkOption {
      type = types.port;
      default = 8082;
      description = "pixiecore 自己的 HTTP 端口（客户端从这里取 iPXE 脚本、内核、initrd）。";
    };

    debug = mkOption {
      type = types.bool;
      default = false;
      description = "打开 pixiecore 的 debug 日志（会打印每个被忽略的 DHCP 请求）。";
    };

    guests = mkOption {
      type = types.attrsOf (types.submodule {
        options = {
          system = mkOption {
            type = types.unspecified;
            description = "该 guest 的 NixOS system（用 config.system.build.* 取内核与 initrd）。";
          };

          macs = mkOption {
            type = types.listOf types.str;
            default = [];
            example = ["52:54:00:12:34:56"];
            description = "允许用这套配置网络引导的网卡 MAC；未登记的机器不会被应答。";
          };

          extraKernelParams = mkOption {
            type = types.listOf types.str;
            default = [];
            description = "追加到内核命令行的参数（除 init= 与该 system 的 boot.kernelParams 之外）。";
          };

          message = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "引导前打印在屏幕上的提示（best-effort）。";
          };
        };
      });
      default = {};
      description = "可以用 PXE 引导的 guest 系统（按 MAC 匹配）。";
    };
  };
}
