{lib, ...}: {
  services.nfs-root = {
    enable = true;
    interface = ["mlx5_0"];
    nfs = {
      rootPath = "/system/zed/nix";
      transport = "rdma";
      multipathPeers = [
        {
          clientIp = "192.168.29.2";
          serverIp = "192.168.29.1";
        }
      ];
    };
  };

  fileSystems."/boot/efi".enable = lib.mkForce false;
}
