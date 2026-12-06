# 在宿主机（homelab）的配置里实例化一台机器的 netboot 系统：
# 用来拿它的 kernel 与自包含 initrd（installer/netboot 格式）去喂网络引导服务
# （这里用来喂 services.pharra.pixiecore-host）。
#
# 和 mkZedGuest.nix 的区别：那个是写死 zed + NFS/NVMF root 的专用版本，
# 这个只做通用的「按 host 目录 + desktop 变体求值出一份 system」。
{
  nixosSystem,
  common-nixos-modules,
  commonSpecialArgs,
  variants,
}: {
  nixpkgs,
  host,
  variant ? "base",
  extraModules ? [],
}:
nixosSystem {
  inherit nixpkgs;
  system = "x86_64-linux";
  specialArgs = commonSpecialArgs;
  nixos-modules =
    [host]
    ++ common-nixos-modules
    ++ [(variants.nixosModule variant)]
    ++ extraModules;
}
