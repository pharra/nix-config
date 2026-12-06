# pixiecore-host：把 homelab 变成 PXE 引导服务器（PXE → HTTP），内核/initrd 直接取自 store。
#
# 两个关键取舍：
#
# 1) 用 API 模式，不用 `pixiecore boot <kernel> <initrd>`。
#    静态模式会应答**所有** PXE 客户端；而同一个 mlx LAN 上还有 iPXE 那条链路
#    （zed_net：dnsmasq → snponly.efi → boot.ipxe → menu.ipxe），
#    两个引导应答者会互相抢，谁先到客户端谁赢。
#    API 模式下 pixiecore 只为 guests 里列出的 MAC 服务：API 返回 404 时 pixiecore
#    静默丢弃请求（见 pixiecore/dhcp.go 的 "Couldn't get bootspec" 分支），
#    所以没登记的机器完全不受影响。
#
# 2) 用 --dhcp-no-bind（proxyDHCP）。
#    IP 地址仍由 dnsmasq 分配，pixiecore 只补 PXE 引导信息，不抢 67 端口。
#    代价是 pixiecore 无法限定网卡（它监听所有接口），所以第 1 点的按 MAC 过滤是必需的。
#
# API 本身是一个 30 行的 python 服务：GET /v1/boot/<mac> → pixiecore 的机器描述 JSON
# （格式见 pixiecore/README.api.md）。kernel/initrd 用 file:// 指到 store 路径，
# pixiecore 自己读文件再转发给客户端，所以不需要额外的文件服务器。
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.services.pharra.pixiecore-host;

  guestOptions = {
    options = {
      system = mkOption {
        type = types.unspecified;
        description = "该 guest 的 NixOS system（用 config.system.build.* 取内核与 initrd）。";
      };

      macs = mkOption {
        type = types.listOf types.str;
        default = [];
        example = ["52:54:00:12:34:56"];
        description = ''
          允许用这套配置网络引导的网卡 MAC。不在列表里的机器不会被应答。
        '';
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
  };

  # 内核 / initrd：netboot 格式的系统（installer/netboot）把整个 store 压进 initrd，
  # 这里自动选那个「自包含」的 initrd；其他系统退回 initialRamdisk。
  kernelPath = guest: "${guest.system.config.system.build.kernel}/${guest.system.config.system.boot.loader.kernelFile}";
  initrdPath = guest:
    if guest.system.config.system.build ? netbootRamdisk
    then "${guest.system.config.system.build.netbootRamdisk}/initrd"
    else "${guest.system.config.system.build.initialRamdisk}/initrd";

  guestSpec = guest: let
    cmdline =
      ["init=${guest.system.config.system.build.toplevel}/init"]
      ++ guest.system.config.boot.kernelParams
      ++ guest.extraKernelParams;
  in
    {
      kernel = "file://${kernelPath guest}";
      initrd = ["file://${initrdPath guest}"];
      cmdline = concatStringsSep " " cmdline;
    }
    // optionalAttrs (guest.message != null) {inherit (guest) message;};

  # MAC → 引导描述。pixiecore 会按小写、冒号分隔的 MAC 查询。
  machines = listToAttrs (concatMap (
      guest:
        map (mac: {
          name = toLower mac;
          value = guestSpec guest;
        })
        guest.macs
    )
    (attrValues cfg.guests));

  machinesFile = pkgs.writeText "pixiecore-machines.json" (builtins.toJSON machines);

  apiServer = pkgs.writeText "pixiecore-api.py" ''
    #!/usr/bin/env python3
    """pixiecore 的机器描述 API：GET /v1/boot/<mac>

    已知 MAC 返回 200 + JSON，其他一律 404（pixiecore 收到非 200 就不应答这台机器）。
    """
    import http.server
    import json
    import sys
    import urllib.parse

    with open(sys.argv[1]) as f:
        machines = {k.lower(): v for k, v in json.load(f).items()}
    port = int(sys.argv[2])


    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            path = urllib.parse.urlparse(self.path).path
            mac = path.rsplit("/", 1)[-1].lower().replace("-", ":")
            spec = machines.get(mac) if path.startswith("/v1/boot/") else None
            if spec is None:
                self.send_error(404)
                return
            body = json.dumps(spec).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)


    http.server.HTTPServer(("127.0.0.1", port), Handler).serve_forever()
  '';
in {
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
      type = types.attrsOf (types.submodule guestOptions);
      default = {};
      description = "可以用 PXE 引导的 guest 系统（按 MAC 匹配）。";
    };
  };

  config = mkIf cfg.enable {
    services.pixiecore = {
      enable = true;
      mode = "api";
      apiServer = "http://127.0.0.1:${toString cfg.apiPort}";
      # 只补 PXE 引导信息，地址仍由 dnsmasq 分配
      dhcpNoBind = true;
      port = cfg.httpPort;
      statusPort = cfg.httpPort;
      openFirewall = true;
      inherit (cfg) debug;
    };

    systemd.services.pixiecore-api = {
      description = "pixiecore boot API (MAC -> kernel/initrd)";
      after = ["network.target"];
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        ExecStart = "${lib.getExe pkgs.python3} ${apiServer} ${machinesFile} ${toString cfg.apiPort}";
        DynamicUser = true;
        Restart = "always";
      };
    };

    # 方便排查：/etc/pixiecore/ 下能看到 API 脚本和最终生成的 MAC → 引导描述
    environment.etc = {
      "pixiecore/api.py".source = apiServer;
      "pixiecore/machines.json".source = machinesFile;
    };

    # API 挂了 pixiecore 也起不来（所有请求都会 404），让它俩绑在一起
    systemd.services.pixiecore = {
      wants = ["pixiecore-api.service"];
      after = ["pixiecore-api.service"];
    };
  };
}
