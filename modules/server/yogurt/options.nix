# Yogurt（基于 acidify-core 的 QQ 协议端，实现 Milky 协议）的 NixOS 模块选项。
#
# 选项结构对齐官方配置文档
# （https://acidify.ntqqrev.org/docs/yogurt/configuration）的 V3 配置，由
# nixos.nix 生成 config.json。
#
# 与官方文档的差异（均已对照 dev.259 / commit 7d727df 源码）：
#
# - 不提供 configVersion：模块固定写 3；上游读到 V1/V2 配置时会自动迁移。
# - protocol.os 只列出当前二进制确实内置 AppInfo 的协议：Linux、Mac、
#   AndroidPhone、AndroidPad。文档还列出 Windows 和 Harmony，但 dev.259 的
#   bundledPCAppInfo 没有 Windows 条目，isAndroid 也不包含 Harmony，选后会
#   直接启动失败，因此不暴露。
# - protocol.version 为 null 时按 os 选一个内置版本（Linux 46494、Mac 52892、
#   Android 9.2.80）。上游默认 "fetched" 在 dev.259 里没有对应的内置 AppInfo
#   （只有 Linux/39038、Linux/46494、Mac/52194、Mac/52892），会导致启动时报
#   "未找到匹配的内置 AppInfo"，所以模块不沿用这个默认值。
# - protocol.password、protocol.pcLagrangeSignToken、milky.http.accessToken 和
#   webhook endpoint 的 accessToken 用 *File 选项表达，由启动脚本在运行期通过
#   jq 注入到 dataDir 下的 config.json（0600），不写进 Nix store。
# - 不提供 debug.enableFaceDetailsApi：上游配置里有该字段但官方文档未介绍，
#   需要时用 extraSettings。
# - milky.ffmpegPath 以 ffmpeg 包的形式暴露；选择包后写成
#   `${ffmpeg}/bin/ffmpeg`。
#
# 首次登录：
# - PC 协议（Linux/Mac）：启动后在终端打印二维码并保存到
#   `${dataDir}/qrcode.png`，用手机 QQ 扫码即可，不需要 stdin。
# - Android 协议：短信/图形验证码需要交互式 stdin，systemd 下无法完成。请先
#   停掉服务，在 dataDir 中以服务用户手动运行 `yogurt` 完成首次登录，生成
#   session-store-android.json 后再启动服务。
#
# 最小用法：
#
#   terminus.yogurt = {
#     enable = true;
#     protocol = {
#       uin = 123456789;
#       signApiUrl = "https://sign.example.com";
#     };
#     milky.http.accessTokenFile = config.age.secrets.yogurt-access-token.path;
#   };
{
  lib,
  self,
  pkgs,
  ...
}:
let
  jsonFormat = pkgs.formats.json { };
  secretFileType = lib.types.nullOr lib.types.externalPath;
in
{
  options.terminus.yogurt = {
    enable = lib.mkEnableOption "Yogurt QQ 协议端（Milky）";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.yogurt;
      defaultText = lib.literalExpression "self.packages.\${pkgs.stdenv.hostPlatform.system}.yogurt";
      description = ''
        服务端包，默认取本 flake 的 `packages.<system>.yogurt`。
      '';
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "yogurt";
      description = ''
        运行服务的用户。默认的 `yogurt` 系统用户由本模块创建（家目录 =
        {option}`terminus.yogurt.dataDir`）；改成已存在的用户时不再创建。
      '';
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "yogurt";
      description = ''
        运行服务的用户组。默认的 `yogurt` 组由本模块创建；改成别的组时需要由
        你（或其他模块）负责创建它。
      '';
    };

    dataDir = lib.mkOption {
      type = lib.types.pathWith {
        inStore = false;
        absolute = true;
      };
      default = "/var/lib/yogurt";
      description = ''
        数据目录，同时是服务的 `WorkingDirectory`、默认用户的家目录，以及
        Yogurt 的配置和运行期状态目录：

        - `config.json`：由本模块在每次启动时生成（含运行期注入的密钥），权限
          0600。上游每次启动都会把它规范化重写，手工修改会被覆盖；
        - `session-store.json` / `session-store-android.json`：登录凭据缓存，
          丢失后需要重新登录；
        - `qrcode.png`：PC 协议首次登录时打印的二维码；
        - `scripts/`：自定义 JavaScript（`*.yogurtx.js`），服务启动时加载；
        - `app-info.json`：{option}`terminus.yogurt.appInfoFile` 的符号链接，
          仅在 `protocol.version = "custom"` 时使用。

        目录由 {option}`systemd.tmpfiles.rules` 以
        {option}`terminus.yogurt.user` / `.group` 的身份、权限 0750 创建。
        必须写成绝对路径字符串（Nix 路径字面量会被复制进 store）。
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        是否在防火墙中放行 {option}`terminus.yogurt.milky.http.port`。
        仅当 `milky.http.host` 不是回环地址、且客户端需要直连时开启。
      '';
    };

    readWritePaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "/srv/yogurt-data" ];
      description = ''
        除 {option}`terminus.yogurt.dataDir` 之外，额外允许服务写入的绝对路径
        （systemd 的 `ReadWritePaths=`）。
      '';
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        KTOR_LOG_LEVEL = "WARN";
      };
      description = ''
        额外的服务进程环境变量（systemd 的 `Environment=`）。例如用
        `KTOR_LOG_LEVEL` 控制 Ktor 的日志级别（`DEBUG` / `INFO` / `WARN` /
        `ERROR`）。
      '';
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.externalPath;
      default = null;
      example = "/run/secrets/yogurt.env";
      description = ''
        服务进程的 `KEY=VALUE` 环境变量文件（systemd 的 `EnvironmentFile=`），
        例如用 agenix / sops-nix 生成。
      '';
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf jsonFormat.type;
      default = { };
      example = {
        debug.enableFaceDetailsApi = true;
      };
      description = ''
        额外合并进 `config.json` 的 JSON 结构，最后合并（覆盖上面生成的同名字段；
        `lib.recursiveUpdate` 语义，列表整体替换）。

        ⚠️ 内容会进入世界可读的 Nix store，**不要放密钥**；密钥请用对应的
        `*File` 选项。上游每次启动都会把 `config.json` 规范化重写并丢弃未知
        字段，所以这里只应写上游 V3 支持的字段（例如
        `debug.enableFaceDetailsApi`、未来新增的配置项）。
      '';
    };

    appInfoFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = "/etc/yogurt/app-info.json";
      description = ''
        自定义 `app-info.json`（协议 AppInfo），对应 `protocol.version =
        "custom"` 时读取的 `<WorkingDirectory>/app-info.json`。设置后由
        tmpfiles 符号链接到 `''${dataDir}/app-info.json`。

        文件会被复制进 Nix store；修改后需要重新部署（会触发服务重启）。
      '';
    };

    protocol = {
      uin = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
        example = 123456789;
        description = ''
          登录的 QQ 号，对应 `protocol.uin`。PC 协议和 Android 协议都必需；为 0
          时模块的断言会报错。
        '';
      };

      os = lib.mkOption {
        type = lib.types.enum [
          "Linux"
          "Mac"
          "AndroidPhone"
          "AndroidPad"
        ];
        default = "Linux";
        description = ''
          协议类型，对应 `protocol.os`。可选值受当前二进制内置的 AppInfo 限制，
          见文件头说明；`Linux` / `Mac` 走 PC 扫码登录，`AndroidPhone` /
          `AndroidPad` 走账号密码登录。
        '';
      };

      version = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "46494";
        description = ''
          协议版本，对应 `protocol.version`。为 `null` 时按
          {option}`terminus.yogurt.protocol.os` 自动选择：

          - `Linux`：`46494`
          - `Mac`：`52892`
          - `AndroidPhone` / `AndroidPad`：`9.2.80`

          也可显式指定内置版本：

          - `Linux`：`39038`、`46494`
          - `Mac`：`52194`、`52892`
          - `AndroidPhone` / `AndroidPad`：`9.1.60`、`9.1.70`、`9.2.0`、
            `9.2.20`、`9.2.80`

          `custom` 表示从 `app-info.json` 读取，需要同时设置
          {option}`terminus.yogurt.appInfoFile`；Android 协议不支持 `fetched`。
          非内置版本会被断言拒绝，请与签名服务支持的版本保持一致。
        '';
      };

      signApiUrl = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "https://sign.example.com";
        description = ''
          签名 API 地址，对应 `protocol.signApiUrl`。**必需**：Yogurt 不内置签名
          API，留空时服务会打印错误并退出，模块的断言也会报错。
        '';
      };

      passwordFile = lib.mkOption {
        type = secretFileType;
        default = null;
        example = "/run/secrets/yogurt-qq-password";
        description = ''
          QQ 密码文件，对应 `protocol.password`；启动脚本在运行期写入
          `config.json`，不进入 Nix store。

          Android 协议必需（密码会以明文保存在 `config.json`，权限 0600）；PC
          协议忽略该值。文件需对 {option}`terminus.yogurt.user` 可读。
        '';
      };

      signTokenFile = lib.mkOption {
        type = secretFileType;
        default = null;
        example = "/run/secrets/yogurt-lagrange-sign-token";
        description = ''
          Lagrange V2 风格签名服务的访问令牌文件，对应
          `protocol.pcLagrangeSignToken`；启动脚本在运行期写入 `config.json`。
        '';
      };

      androidUseLegacySign = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          是否使用旧版 Android 签名 API，对应 `protocol.androidUseLegacySign`。
          仅在 Android 协议下生效。
        '';
      };

      autoRenewSession = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          是否自动续约登录凭据，对应 `protocol.autoRenewSession`（仅 PC 协议
          生效）。
        '';
      };
    };

    milky = {
      http = {
        host = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
          example = "0.0.0.0";
          description = ''
            Milky HTTP 服务监听地址，对应 `milky.http.host`。默认只监听回环
            地址；对外暴露前请设置
            {option}`terminus.yogurt.milky.http.accessTokenFile`，并确认前面有
            反向代理或防火墙。
          '';
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 3000;
          description = ''
            Milky HTTP 服务端口，对应 `milky.http.port`。服务默认清空
            capabilities，因此低于 1024 的端口无法直接绑定。
          '';
        };

        prefix = lib.mkOption {
          type = lib.types.str;
          default = "";
          example = "/mybot";
          description = ''
            路由前缀，对应 `milky.http.prefix`。为空时 API 挂在 `/api`、事件流
            挂在 `/event`；设置后挂到 `''${prefix}/api` 和 `''${prefix}/event`。
            必须以 `/` 开头且不带结尾的 `/`。
          '';
        };

        accessTokenFile = lib.mkOption {
          type = secretFileType;
          default = null;
          example = "/run/secrets/yogurt-access-token";
          description = ''
            Milky HTTP API / SSE / WebSocket 的访问令牌文件，对应
            `milky.http.accessToken`；启动脚本在运行期写入 `config.json`。

            客户端需在请求头中带 `Authorization: Bearer <token>`（或在 query 中
            带 `access_token`）。设置后上游才会跳过「监听非回环地址且无令牌」的
            警告与 10 秒延迟。
          '';
        };

        corsOrigins = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "https://bot.example.com" ];
          description = ''
            允许的 CORS 来源，对应 `milky.http.corsOrigins`。为空数组时允许所有
            来源（上游行为）；非空时按列表精确匹配。
          '';
        };
      };

      webhook = {
        endpoints = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                url = lib.mkOption {
                  type = lib.types.nonEmptyStr;
                  description = "Webhook 推送地址，对应 `endpoints[].url`。";
                };

                accessTokenFile = lib.mkOption {
                  type = secretFileType;
                  default = null;
                  description = ''
                    该 webhook 的访问令牌文件，对应 `endpoints[].accessToken`；
                    启动脚本在运行期写入 `config.json`。接收端应校验请求头中的
                    `Authorization: Bearer <token>`。
                  '';
                };
              };
            }
          );
          default = [ ];
          example = [
            {
              url = "https://bot.example.com/webhook";
              accessTokenFile = "/run/secrets/yogurt-webhook-token";
            }
          ];
          description = ''
            WebHook 推送端点列表，对应 `milky.webhook.endpoints`。所有端点的
            `accessToken` 为空时上游不会添加鉴权头；需要鉴权时逐项设置
            `accessTokenFile`。
          '';
        };
      };

      reportSelfMessage = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          是否上报自己发送的消息，对应 `milky.reportSelfMessage`。
        '';
      };

      preloadContacts = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          是否在启动时预加载联系人列表，对应 `milky.preloadContacts`。开启可以
          提升响应速度并修复部分 uid 解析问题，但会明显增加启动时间和内存占用。
        '';
      };

      ffmpeg = lib.mkOption {
        type = lib.types.nullOr lib.types.package;
        default = null;
        example = pkgs.ffmpeg;
        description = ''
          可选的 FFmpeg 包。非 null 时写入 `milky.ffmpegPath`（即
          `''${ffmpeg}/bin/ffmpeg`）；默认 null 表示使用 Yogurt 内置的媒体处理
          能力。处理较大媒体文件（≥100MB）时建议设置。
        '';
      };
    };

    logging = {
      ansiLevel = lib.mkOption {
        type = lib.types.enum [
          "NONE"
          "ANSI16"
          "ANSI256"
          "TRUECOLOR"
        ];
        default = "ANSI256";
        description = ''
          日志 ANSI 颜色级别，对应 `logging.ansiLevel`。写入 journal 时如果不想
          保留转义序列，可设为 `NONE`。
        '';
      };

      coreLogLevel = lib.mkOption {
        type = lib.types.enum [
          "VERBOSE"
          "DEBUG"
          "INFO"
          "WARN"
          "ERROR"
        ];
        default = "DEBUG";
        description = ''
          Yogurt 自身日志的最低级别，对应 `logging.coreLogLevel`。
        '';
      };
    };

    security = {
      skipOnLaunchListenAddressCheck = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          是否跳过「监听 0.0.0.0 且未设置 accessToken」的启动检查，对应
          `security.skipOnLaunchListenAddressCheck`。默认 false 时上游会打印
          警告并延迟 10 秒启动。
        '';
      };
    };
  };
}
