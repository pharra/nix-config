# Pixiecore's DHCP proxy and HTTP file server. Address assignment stays with dnsmasq.
{
  config,
  lib,
  ...
}:
with lib; let
  cfg = config.services.pharra.pixiecore-host;
in {
  config = mkIf cfg.enable {
    services.pixiecore = {
      enable = true;
      mode = "api";
      apiServer = "http://127.0.0.1:${toString cfg.apiPort}";
      dhcpNoBind = true;
      port = cfg.httpPort;
      statusPort = cfg.httpPort;
      openFirewall = true;
      inherit (cfg) debug;
    };

    # Pixiecore's API must be available before DHCP requests are served.
    systemd.services.pixiecore = {
      wants = ["pixiecore-api.service"];
      after = ["pixiecore-api.service"];
    };
  };
}
