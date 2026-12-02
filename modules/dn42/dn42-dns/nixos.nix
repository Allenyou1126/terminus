{ config, lib, ... }:

let
  cfg = config.terminus.dn42.dns;
in
{
  config = lib.mkIf cfg.enable {
    terminus.dn42.coredns = {
      enable = true;
      serverBlocks = [
        # DN42 正向 DNS
        {
          zone = "dn42";
          openFirewall = false;
          plugins = [
            "log"
            (
              [
                "forward"
                "."
              ]
              ++ cfg.remote.dn42
            )
            [
              "bind"
              "127.0.0.1"
            ]
          ];
        }
        # DN42 反向 DNS
        {
          zone = ".";
          openFirewall = false;
          plugins = [
            "log"
            ([
              "view"
              "dn42-reverse"
              ''
                {
                  expr name() matches '^(.*\\.)?(2[0-3]\\.172\\.in-addr\\.arpa\\.|d\\.f\\.ip6\\.arpa\\.)$'
                }
              ''
            ])
            (
              [
                "forward"
                "."
              ]
              ++ cfg.remote.dn42
            )
            [
              "bind"
              "127.0.0.1"
            ]
          ];
        }
        # 公网 DNS
        {
          zone = ".";
          openFirewall = false;
          plugins = [
            "log"
            (
              [
                "forward"
                "."
              ]
              ++ cfg.remote.clearnet
            )
            [
              "bind"
              "127.0.0.1"
            ]
          ];
        }
      ];
    };

    networking.nameservers = [ "127.0.0.1" ];
  };
}
