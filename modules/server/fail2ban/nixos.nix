{ lib, config, ... }:

{
  config = lib.mkIf config.terminus.fail2ban.enable {
    services.fail2ban.enable = true;
  };
}
