{ ... }:
{
  imports = [
    ./deepseek-harness
    ./nokoribi-bot.nix
    ./openviking.nix
    ./yogurt.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  system.stateVersion = "25.11";

  terminus.nodeExporter = {
    enable = true;
    allowedSources = [
      "192.168.100.0/24"
      "192.168.103.0/24"
    ];
  };
}
