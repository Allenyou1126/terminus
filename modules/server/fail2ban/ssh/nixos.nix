{ lib, config, ... }:

{
  config = lib.mkIf (config.terminus.fail2ban.enable && config.terminus.fail2ban.ssh.enable) {
    # Do nothing since NixOS's Fail2ban Module enables SSH Fail2ban by default.
  };
}
