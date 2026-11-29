# Yogurt 服务实现：生成 config.json、启动脚本、systemd 单元、运行用户/目录
# 与防火墙。选项定义见同目录 options.nix。
#
# 数据流：
#   选项 → 生成的 config.json（非敏感值 + 空密钥占位，进 store）
#        → 启动脚本把它以 0600 安装到 dataDir，并用 jq 注入 *File 里的密钥
#        → exec Yogurt（WorkingDirectory = dataDir）
#
# 为什么不能直接把 store 里的 config.json 符号链接到 dataDir：上游
# `loadConfigAndUpdate()` 每次启动都会把 config.json 规范化重写，只读的
# store 路径会写失败，因此必须使用 dataDir 下的可写副本。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.terminus.yogurt;

  jsonFormat = pkgs.formats.json { };

  dataDir = toString cfg.dataDir;

  isAndroid = lib.elem cfg.protocol.os [
    "AndroidPhone"
    "AndroidPad"
  ];

  # 与 dev.259 的 bundledPCAppInfo / bundledAndroidAppInfo 对齐。
  defaultVersion =
    {
      Linux = "46494";
      Mac = "52892";
      AndroidPhone = "9.2.80";
      AndroidPad = "9.2.80";
    }
    .${cfg.protocol.os};

  effectiveVersion = if cfg.protocol.version == null then defaultVersion else cfg.protocol.version;

  allowedVersions =
    {
      Linux = [
        "39038"
        "46494"
      ];
      Mac = [
        "52194"
        "52892"
      ];
      AndroidPhone = [
        "9.1.60"
        "9.1.70"
        "9.2.0"
        "9.2.20"
        "9.2.80"
      ];
      AndroidPad = [
        "9.1.60"
        "9.1.70"
        "9.2.0"
        "9.2.20"
        "9.2.80"
      ];
    }
    .${cfg.protocol.os};

  loopbackHosts = [
    "127.0.0.1"
    "::1"
    "localhost"
  ];

  # 非敏感配置；密钥字段留空，由启动脚本注入。
  generatedConfig = {
    configVersion = 3;

    protocol = {
      uin = cfg.protocol.uin;
      password = "";
      os = cfg.protocol.os;
      version = effectiveVersion;
      signApiUrl = cfg.protocol.signApiUrl;
      pcLagrangeSignToken = "";
      androidUseLegacySign = cfg.protocol.androidUseLegacySign;
      autoRenewSession = cfg.protocol.autoRenewSession;
    };

    milky = {
      http = {
        host = cfg.milky.http.host;
        port = cfg.milky.http.port;
        prefix = cfg.milky.http.prefix;
        accessToken = "";
        corsOrigins = cfg.milky.http.corsOrigins;
      };

      webhook.endpoints = map (endpoint: {
        url = endpoint.url;
        accessToken = "";
      }) cfg.milky.webhook.endpoints;

      reportSelfMessage = cfg.milky.reportSelfMessage;
      preloadContacts = cfg.milky.preloadContacts;
      ffmpegPath = if cfg.milky.ffmpeg == null then "" else "${cfg.milky.ffmpeg}/bin/ffmpeg";
    };

    logging = {
      inherit (cfg.logging) ansiLevel coreLogLevel;
    };

    security = {
      inherit (cfg.security) skipOnLaunchListenAddressCheck;
    };
  };

  effectiveConfig = lib.recursiveUpdate generatedConfig cfg.extraSettings;

  baseConfig = jsonFormat.generate "yogurt-config.json" effectiveConfig;

  webhookSecrets = lib.concatStrings (
    lib.imap0 (
      index: endpoint:
      lib.optionalString (endpoint.accessTokenFile != null) ''
        read_secret webhook_token_${toString index} "terminus.yogurt.milky.webhook.endpoints[${toString index}].accessTokenFile" ${lib.escapeShellArg (toString endpoint.accessTokenFile)}
        set_secret "$webhook_token_${toString index}" '.milky.webhook.endpoints[${toString index}].accessToken = $v'
      ''
    ) cfg.milky.webhook.endpoints
  );

  secretSnippets =
    lib.optionalString (cfg.protocol.passwordFile != null) ''
      read_secret protocol_password terminus.yogurt.protocol.passwordFile ${lib.escapeShellArg (toString cfg.protocol.passwordFile)}
      set_secret "$protocol_password" '.protocol.password = $v'
    ''
    + lib.optionalString (cfg.protocol.signTokenFile != null) ''
      read_secret protocol_sign_token terminus.yogurt.protocol.signTokenFile ${lib.escapeShellArg (toString cfg.protocol.signTokenFile)}
      set_secret "$protocol_sign_token" '.protocol.pcLagrangeSignToken = $v'
    ''
    + lib.optionalString (cfg.milky.http.accessTokenFile != null) ''
      read_secret http_access_token terminus.yogurt.milky.http.accessTokenFile ${lib.escapeShellArg (toString cfg.milky.http.accessTokenFile)}
      set_secret "$http_access_token" '.milky.http.accessToken = $v'
    ''
    + webhookSecrets;

  startScript = pkgs.writeShellScript "yogurt-start" ''
    set -euo pipefail
    umask 077

    cfgFile=${lib.escapeShellArg "${dataDir}/config.json"}

    read_secret() {
      local var="$1" option="$2" file="$3"
      if [ ! -s "$file" ] || [ ! -r "$file" ]; then
        echo "terminus.yogurt：$option 指向的文件不存在、为空或不可读：$file" >&2
        exit 1
      fi
      printf -v "$var" '%s' "$(< "$file")"
    }

    set_secret() {
      local value="$1" program="$2" tmp="$cfgFile.tmp"
      ${pkgs.jq}/bin/jq --arg v "$value" "$program" "$cfgFile" > "$tmp"
      ${pkgs.coreutils}/bin/mv "$tmp" "$cfgFile"
    }

    ${pkgs.coreutils}/bin/install -m 0600 ${baseConfig} "$cfgFile"

    ${secretSnippets}

    exec ${lib.escapeShellArg "${cfg.package}/bin/yogurt"} "$@"
  '';

  # 服务只需要「监听端口、读写 dataDir、访问签名 API / QQ / webhook」。
  # 不加 MemoryDenyWriteExecute：Kotlin/Native 运行时可能使用可执行内存。
  hardening = {
    NoNewPrivileges = true;
    PrivateDevices = true;
    PrivateTmp = true;
    ProtectClock = true;
    ProtectControlGroups = true;
    ProtectHome = true;
    ProtectKernelLogs = true;
    ProtectKernelModules = true;
    ProtectKernelTunables = true;
    ProtectSystem = "strict";
    # AF_UNIX：journald、nss（DNS）；AF_INET/AF_INET6：签名 API、QQ、HTTP；
    # AF_NETLINK：枚举网卡 / 解析地址。
    RestrictAddressFamilies = [
      "AF_INET"
      "AF_INET6"
      "AF_UNIX"
      "AF_NETLINK"
    ];
    RestrictNamespaces = true;
    RestrictRealtime = true;
    RestrictSUIDSGID = true;
    LockPersonality = true;
    SystemCallArchitectures = "native";
    CapabilityBoundingSet = [ "" ];
    AmbientCapabilities = [ "" ];
    # config.json 含明文密码 / 令牌，禁止其他用户读取服务创建的文件。
    UMask = "0077";
  };
in
{
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.protocol.uin != 0;
        message = "terminus.yogurt.protocol.uin 不能为 0：Yogurt 需要一个 QQ 号才能启动";
      }
      {
        assertion = cfg.protocol.signApiUrl != "";
        message = "terminus.yogurt.protocol.signApiUrl 不能为空：Yogurt 不内置签名 API，请填写可用的签名服务地址";
      }
      {
        assertion = !isAndroid || cfg.protocol.passwordFile != null;
        message = "terminus.yogurt.protocol.os 为 AndroidPhone/AndroidPad 时必须设置 protocol.passwordFile";
      }
      {
        assertion = effectiveVersion == "custom" || builtins.elem effectiveVersion allowedVersions;
        message =
          "terminus.yogurt.protocol.version = \"${effectiveVersion}\" 不是 ${cfg.protocol.os} 的内置版本；"
          + "可选值见 terminus.yogurt.protocol.version 的文档，或设为 \"custom\" 并配置 appInfoFile";
      }
      {
        assertion = effectiveVersion != "custom" || cfg.appInfoFile != null;
        message = "terminus.yogurt.protocol.version = \"custom\" 时必须设置 appInfoFile";
      }
      {
        assertion = cfg.milky.http.prefix == "" || lib.hasPrefix "/" cfg.milky.http.prefix;
        message = "terminus.yogurt.milky.http.prefix 必须以 / 开头（或留空）";
      }
    ];

    warnings =
      lib.optional (cfg.appInfoFile != null && effectiveVersion != "custom") (
        "terminus.yogurt.appInfoFile 只在 protocol.version = \"custom\" 时生效，当前配置会被忽略"
      )
      ++ lib.optional isAndroid (
        "terminus.yogurt：Android 协议首次登录需要交互式输入短信/图形验证码，"
        + "systemd 下无法完成；请先停掉服务，在 ${dataDir} 中以 ${cfg.user} 手动运行 yogurt 完成登录"
      )
      ++ lib.optional (cfg.openFirewall && lib.elem cfg.milky.http.host loopbackHosts) (
        "terminus.yogurt.openFirewall 已开启，但 milky.http.host = \"${cfg.milky.http.host}\" 只监听回环地址，放行端口不会让外部访问到服务"
      )
      ++
        lib.optional
          (
            !(lib.elem cfg.milky.http.host loopbackHosts)
            && cfg.milky.http.accessTokenFile == null
            && !cfg.security.skipOnLaunchListenAddressCheck
          )
          (
            "terminus.yogurt.milky.http.host = \"${cfg.milky.http.host}\" 会监听非回环地址，"
            + "但未设置 milky.http.accessTokenFile：上游会打印警告并延迟 10 秒启动；建议设置访问令牌"
          );

    users.users.${cfg.user} = lib.mkIf (cfg.user == "yogurt") {
      isSystemUser = true;
      group = cfg.group;
      home = cfg.dataDir;
      homeMode = "0750";
      createHome = true;
      description = "Yogurt QQ 协议端";
    };

    users.groups.${cfg.group} = lib.mkIf (cfg.group == "yogurt") { };

    systemd.tmpfiles.rules = [
      "d ${dataDir} 0750 ${cfg.user} ${cfg.group} -"
    ]
    ++ lib.optional (cfg.appInfoFile != null) "L+ ${dataDir}/app-info.json - - - - ${cfg.appInfoFile}";

    networking.firewall.allowedTCPPorts = lib.optional cfg.openFirewall cfg.milky.http.port;

    systemd.services.yogurt = {
      description = "Yogurt QQ protocol backend (Milky)";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];

      environment = cfg.environment;

      # 配置内容变化时 ExecStart（脚本路径）通常不变，用 restartTriggers 让
      # nixos-rebuild / colmena 在配置或 app-info.json 变化时重启服务。
      restartTriggers = [ baseConfig ] ++ lib.optional (cfg.appInfoFile != null) cfg.appInfoFile;

      unitConfig.RequiresMountsFor = [ dataDir ];

      serviceConfig = hardening // {
        Type = "simple";
        ExecStart = "${startScript}";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = dataDir;
        EnvironmentFile = lib.optional (cfg.environmentFile != null) cfg.environmentFile;
        Restart = "on-failure";
        RestartSec = 5;
        ReadWritePaths = [ dataDir ] ++ cfg.readWritePaths;
      };
    };
  };
}
