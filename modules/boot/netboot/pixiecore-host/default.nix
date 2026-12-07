# Compose the Pixiecore option schema, per-MAC API, and proxy-DHCP service.
{
  imports = [
    ./options.nix
    ./api.nix
    ./service.nix
  ];
}
