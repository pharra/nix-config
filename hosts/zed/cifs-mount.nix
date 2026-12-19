_: {
  # mount a smb/cifs share
  services.rpcbind.enable = true; # needed for NFS

  systemd.mounts = [
    {
      type = "ext4";
      what = "/dev/disk/by-label/fluent";
      where = "/game";
      options = "x-systemd.automount,x-systemd.idle-timeout=1min,x-systemd.device-timeout=20,nofail";
      after = ["nvme-auto-game.service"];
      requires = ["nvme-auto-game.service"];
      wantedBy = ["multi-user.target"];
      unitConfig.DefaultDependencies = "no";
    }
  ];

  # systemd.services.ntfsfix = {
  #   enable = false;
  #   bindsTo = ["dev-disk-by\\x2duuid-10DAC033DAC0173E.device"];
  #   after = ["dev-disk-by\\x2duuid-10DAC033DAC0173E.device"];
  #   serviceConfig = {
  #     Type = "oneshot";
  #     ExecStart = ["${pkgs.ntfs3g}/bin/ntfsfix -d /dev/disk/by-uuid/10DAC033DAC0173E"];
  #   };
  # };

  # systemd.automounts = [
  #   {
  #     wantedBy = ["multi-user.target"];
  #     automountConfig = {
  #       TimeoutIdleSec = "600";
  #     };
  #     after = ["nvme-auto-fluent.service"];
  #     where = "/fluent";
  #   }
  # ];

  services.pharra.nvme-auto = [
    {
      name = "game";
      address = "192.168.29.1";
      target = "nqn.2016-06.io.spdk:fluent";
      type = "rdma";
    }

    # oct drive for guesthouse vm
    {
      name = "oct";
      address = "192.168.29.1";
      target = "nqn.2016-06.io.spdk:oct";
      type = "rdma";
    }
  ];

  services.udev.extraRules = ''
    # OCT NVMe drives
    SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_SERIAL}=="SPDK_OCT1_001_1", OWNER="1000", MODE="0600"
    SUBSYSTEM=="block", ENV{DEVTYPE}=="disk", ENV{ID_SERIAL}=="SPDK_OCT1_001_2", OWNER="1000", MODE="0600"

    # usb devices
    # fine microphone
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="3142", ATTRS{idProduct}=="00a8", OWNER="1000", MODE="0600"
    # apple
    SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="05ac", OWNER="1000", MODE="0600"
  '';

  fileSystems."/fluent" = {
    device = "192.168.29.1:/share";
    fsType = "nfs";
    # 关机/kexec 时先停用户会话，再卸载 /fluent；
    # 否则 VS Code、shell 等进程的 cwd 在 /fluent 下会导致
    # umount.nfs4: device is busy，卡在 Local File Systems。
    options = ["x-systemd.automount" "x-systemd.idle-timeout=1min" "x-systemd.before=user@1000.service" "nofail" "nfsvers=4.2" "proto=rdma" "port=20049" "async"];
  };
}
