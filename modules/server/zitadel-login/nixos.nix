# ZITADEL Login V2 前端服务实现：systemd 单元、运行用户/组、状态目录与防火墙。
# 选项定义见同目录 options.nix。
#
# ProtectSystem / ProtectHome 用 mkDefault，主机配置可以覆盖；其他 hardening
# 项如需放宽，可用 lib.mkForce 覆盖 service 的对应配置。
{
  config,
  lib,
  ...
}:
let
  cfg = config.terminus.zitadelLogin;

  stateDir = "/var/lib/zitadel-login";
in
{
  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = lib.mkIf (cfg.user == "zitadel-login") {
      isSystemUser = true;
      group = cfg.group;
    };
    users.groups.${cfg.group} = lib.mkIf (cfg.group == "zitadel-login") { };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];

    systemd.services.zitadel-login = {
      description = "ZITADEL Login V2 Frontend";
      wantedBy = [ "multi-user.target" ];
      wants = [
        "network-online.target"
        "zitadel.service"
      ];
      after = [
        "network-online.target"
        "zitadel.service"
      ];

      # 固定值放在后面，避免被 environment 里的同名键意外覆盖。
      environment = cfg.environment // {
        HOME = stateDir;
        NODE_ENV = "production";
        HOSTNAME = cfg.host;
        PORT = toString cfg.port;
        NEXT_PUBLIC_BASE_PATH = "/ui/v2/login";
        ZITADEL_API_URL = cfg.apiUrl;
        NEXT_TELEMETRY_DISABLED = "1";
      };

      serviceConfig = {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 5;

        StateDirectory = "zitadel-login";
        EnvironmentFile = lib.optional (cfg.environmentFile != null) cfg.environmentFile;

        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = lib.mkDefault true;
        ProtectSystem = lib.mkDefault "strict";
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        CapabilityBoundingSet = [ "" ];
        AmbientCapabilities = [ "" ];
      };
    };
  };
}
