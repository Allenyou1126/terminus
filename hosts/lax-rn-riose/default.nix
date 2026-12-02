{ ... }:
{
  imports = [
    ./dn42/bird.nix
    ./dn42/bird-lg-proxy.nix
    ./dn42/dns.nix
    ./dn42/wireguard.nix
  ];

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/vda";

  system.stateVersion = "25.11";

  terminus.nodeExporter = {
    enable = true;
    allowedSources = [ "106.14.99.198" ];
  };
}
