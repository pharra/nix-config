{lib, ...}: {
  services.nvmf-root.iscsi = {
    enable = true;
    initiatorName = "iqn.2020-08.org.linux-iscsi.initiatorhost:zed_net";
    discoveryAddress = "192.168.29.1";
    targetName = "iqn.2016-06.io.spdk:zednetefi";
  };

  fileSystems."/boot/efi".device = lib.mkForce "/dev/disk/by-label/zednetefi";
}
