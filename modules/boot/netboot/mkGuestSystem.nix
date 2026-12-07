# Build an isolated NixOS system for a guest that the current host will boot over the network.
{mkConfiguredSystem}: {
  hostModule,
  system ? "x86_64-linux",
  variant ? "base",
  extraModules ? [],
  specialArgs ? {},
}:
mkConfiguredSystem {
  inherit system variant extraModules specialArgs;
  nixos-modules = [hostModule];
}
