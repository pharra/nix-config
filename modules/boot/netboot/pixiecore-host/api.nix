# Build the per-MAC Pixiecore API and expose its inputs for diagnostics.
{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.services.pharra.pixiecore-host;

  guestSpec = guest: let
    artifacts = import ../boot-artifacts.nix {
      system = guest.system;
      initrdKind = "netboot";
    };
    cmdline =
      ["init=${artifacts.init}"]
      ++ artifacts.kernelParams
      ++ guest.extraKernelParams;
  in
    {
      kernel = "file://${artifacts.kernel}";
      initrd = ["file://${artifacts.initrd}"];
      cmdline = concatStringsSep " " cmdline;
    }
    // optionalAttrs (guest.message != null) {inherit (guest) message;};

  entries = concatMap (
    guest:
      map (mac: {
        name = toLower mac;
        value = guestSpec guest;
      })
      guest.macs
  ) (attrValues cfg.guests);

  machines = listToAttrs entries;
  machineMacs = map (entry: entry.name) entries;

  machinesFile = pkgs.writeText "pixiecore-machines.json" (builtins.toJSON machines);

  apiServer = pkgs.writeText "pixiecore-api.py" ''
    #!/usr/bin/env python3
    """pixiecore API: GET /v1/boot/<mac> returns one machine's boot specification."""
    import http.server
    import json
    import sys
    import urllib.parse

    with open(sys.argv[1]) as f:
        machines = {k.lower(): v for k, v in json.load(f).items()}
    port = int(sys.argv[2])


    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            parts = urllib.parse.urlparse(self.path).path.split("/")
            mac = parts[-1].lower().replace("-", ":")
            spec = machines.get(mac) if len(parts) == 4 and parts[1:3] == ["v1", "boot"] else None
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
  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = length machineMacs == length (unique machineMacs);
        message = "services.pharra.pixiecore-host: a MAC address may only be assigned to one guest.";
      }
    ];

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

    environment.etc = {
      "pixiecore/api.py".source = apiServer;
      "pixiecore/machines.json".source = machinesFile;
    };
  };
}
