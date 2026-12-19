{ lib, ... }:

{
  options.terminus.fail2ban.ssh = {
    enable = lib.mkEnableOption "fail2ban for sshd service";
  };
}
