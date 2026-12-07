# 纯内存网络启动 guest（hostname bare）：没有磁盘，所有东西都在内存里，关机即清空。
#
# 文件系统布局来自 nixpkgs 的 installer/netboot 格式：
#   /                tmpfs
#   /nix/.ro-store   整个 store 的 squashfs 镜像（压缩后塞在 initrd 里，开机时一起读进内存）
#   /nix/.rw-store   tmpfs（overlay 的写入层）
#   /nix/store       overlay（只读 squashfs + 可写 tmpfs）
# 所以内核 + initrd 加起来接近 1 GB，需要足够的内存（开 libvirt 会更胖）。
#
# 没有磁盘也就没有 ESP，不装本地引导器：三种用法
#   - homelab 上的 pixiecore 做 PXE 引导（services.pharra.pixiecore-host）
#   - system.build.kexecTree（bzImage + initrd.gz + kexec-boot 脚本）
#   - system.build.netbootIpxeScript
{modulesPath, ...}: {
  imports = [
    "${modulesPath}/installer/netboot/netboot.nix"
  ];

  services.pharra.common.enable = true;

  # 内存机器上这些没意义：异构模拟、文档闭包都会白占几百 MB 内存
  services.pharra.libvirt.enable = true;
  # kvmfr（Looking Glass 那种帧中继）要占 256 MB 固定内存，内存机器上不开
  services.pharra.libvirt.enableKvmfr = false;
  boot.binfmt.emulatedSystems = [];
  documentation.enable = false;
  # 不开固件（linux-firmware 约 900 MB）。要跑在真实硬件上/需要 wifi 时删掉这一行
  hardware.enableRedistributableFirmware = false;

  networking.hostName = "bare";

  boot.loader.systemd-boot.enable = false;

  # 关机即清空，GC 没有意义
  nix.gc.automatic = false;

  system.stateVersion = "26.05";
}
