{ lib, ... }:

{
  options.terminus.dn42.dns = {
    enable = lib.mkEnableOption "DN42 本地 DNS，支持解析 *.dn42 域名";

    remote = {
      dn42 = lib.mkOption {
        type = lib.types.nonEmptyListOf lib.types.str;
        default = [
          "172.20.0.53"
          "172.23.0.53"
        ];
        example = [
          "172.20.0.53"
          "172.23.0.53"
        ];
        description = "上游 DN42 DNS 服务器地址列表。";
      };

      clearnet = lib.mkOption {
        type = lib.types.nonEmptyListOf lib.types.str;
        default = [ "8.8.8.8" ];
        example = [ "1.1.1.1" ];
        description = "上游公网 DNS 服务器地址列表。";
      };
    };
  };
}
