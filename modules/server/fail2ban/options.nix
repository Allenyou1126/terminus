{ lib, ... }:

{
  options.terminus.fail2ban = {
    enable = lib.mkEnableOption "fail2ban service";
  };
}
