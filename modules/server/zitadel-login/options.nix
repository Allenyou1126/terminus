# ZITADEL Login V2 前端（独立部署的 Next.js 登录 UI）的选项。
#
# 最小用法（凭据由 agenix 提供）：
#
#   terminus.zitadelLogin = {
#     enable = true;
#     environmentFile = config.age.secrets.zitadel-login-env.path;
#   };
#
# 注意：
# - 本模块只部署登录前端；现有 ZITADEL 实例的 loginV2 功能开关仍需在
#   Console 或 Feature API 中打开（见各主机自己的 ZITADEL 配置）。
# - 前端包固定以 `/ui/v2/login` 作为 Next.js basePath，反向代理也应路由该路径。
# - 凭据放在 environmentFile（KEY=VALUE，通常来自 agenix），不要写进 Nix store。
#   Login V2 源码只读取 `ZITADEL_SERVICE_USER_TOKEN`，不读取 `_FILE` 变体，
#   所以 PAT 需要以环境变量形式提供。
{
  lib,
  pkgs,
  self,
  ...
}:
{
  options.terminus.zitadelLogin = {
    enable = lib.mkEnableOption "ZITADEL Login V2 前端服务";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.zitadel-login;
      defaultText = lib.literalExpression "self.packages.\${pkgs.stdenv.hostPlatform.system}.zitadel-login";
      description = ''
        Login V2 前端包；默认取本 flake 的 `packages.<system>.zitadel-login`。
        必须与 `services.zitadel` 使用同一上游版本。
      '';
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "zitadel-login";
      description = ''
        运行服务的用户。默认的 `zitadel-login` 系统用户由本模块创建；
        改成已存在的用户时不再创建。
      '';
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "zitadel-login";
      description = ''
        运行服务的用户组。默认的 `zitadel-login` 组由本模块创建；
        改成别的组时需要由你（或其他模块）负责创建它。
      '';
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = ''
        监听地址，写入 Login V2 的 `HOSTNAME` 环境变量。默认只监听回环，
        由同机的反向代理转发 `/ui/v2/login`。
      '';
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 39997;
      description = ''
        监听端口，写入 `PORT` 环境变量。反向代理的 `/ui/v2/login` 应指向
        同一端口。
      '';
    };

    apiUrl = lib.mkOption {
      type = lib.types.str;
      default = "http://127.0.0.1:39999";
      example = "http://127.0.0.1:39999";
      description = ''
        Login V2 服务端访问 ZITADEL API 的地址，写入 `ZITADEL_API_URL`。
        默认假设 ZITADEL 监听 `127.0.0.1:39999`；如果修改了
        `services.zitadel.settings.Port`，这里也要同步修改。
      '';
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        EMAIL_VERIFICATION = "true";
      };
      description = ''
        额外的服务环境变量，映射到 systemd 的 `Environment=`。用于设置模块
        未暴露的上游环境变量；模块自己生成的 `HOME`、`NODE_ENV`、`HOSTNAME`、
        `PORT`、`NEXT_PUBLIC_BASE_PATH`、`ZITADEL_API_URL`、
        `NEXT_TELEMETRY_DISABLED` 会覆盖这里的同名键。
      '';
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.externalPath;
      default = null;
      example = "/run/secrets/zitadel-login.env";
      description = ''
        `KEY=VALUE` 格式的环境变量文件（systemd `EnvironmentFile=`），通常由
        agenix / sops-nix 生成。需要提供 Login V2 的 API 凭据和会话签名密钥，
        例如 `ZITADEL_SERVICE_USER_TOKEN` 与 `ZITADEL_SESSION_COOKIE_SECRET`。
        登录源码不读取 `ZITADEL_SERVICE_USER_TOKEN_FILE`，不要把 PAT 只写进
        文件路径变量。
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "是否在防火墙中放行 {option}`terminus.zitadelLogin.port`。默认关闭，供同机反向代理访问。";
    };
  };
}
