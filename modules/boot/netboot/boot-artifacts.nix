# Shared paths and command-line data for a NixOS system booted over the network.
{
  system,
  initrdKind ? "initial",
}: let
  config = system.config;
  hasNetbootRamdisk = config.system.build ? netbootRamdisk;
in {
  kernel = "${config.system.build.kernel}/${config.system.boot.loader.kernelFile}";
  init = "${config.system.build.toplevel}/init";
  kernelParams = config.boot.kernelParams;
  initrd =
    if initrdKind == "netboot" && hasNetbootRamdisk
    then "${config.system.build.netbootRamdisk}/initrd"
    else "${config.system.build.initialRamdisk}/initrd";
}
