{ ... }:

{
  imports = [
    ./session-auto-resume.nix
    ./preset-nokoribi.nix
    ./im.nix
    ./ssh-config.nix
    ./sandbox.nix
  ];

  terminus.deepseekHarness.server = {
    enable = true;
    host = "192.168.100.60";
    publicUrl = "https://dsh.allenyou.top/";
    trustedHosts = [ "dsh.allenyou.top" ];
    openFirewall = true;
  };
}
