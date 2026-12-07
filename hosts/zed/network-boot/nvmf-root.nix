{lib, ...}: {
  services.zfs-config.poolName = lib.mkForce "zed_net";

  services.nvmf-root = {
    enable = true;
    interface = ["mlx5_0"];
    nvmf = {
      enable = true;
      transport = "rdma";
      target = "nqn.2016-06.io.spdk:zed_net";
      address = "192.168.29.1";
      port = 4420;
    };
    network.dhcp = "ipv4";
  };
}
