{
  config,
  inputs,
  terminus,
  ...
}:

{
  imports = [ inputs.nokoribi-bot.nixosModules.default ];

  age.secrets.nokoribi-bot = terminus.secrets.secret {
    name = "services/nokoribi-bot";
  };

  services.nokoribi-bot = {
    enable = true;
    environmentFile = config.age.secrets.nokoribi-bot.path;

    server = {
      listen = "192.168.100.60";
      port = 15156;
    };
    openFirewall = true;

    # App ID / Secret 由 systemd EnvironmentFile 注入，不写进 Nix store。
    qq = {
      appId = "\${NOKORIBI_QQ_APP_ID}";
      appSecret = "\${NOKORIBI_QQ_APP_SECRET}";
    };

    plugins = {
      guess-word = {
        maxWordsPerBank = 0;
        hintIntervalMinutes = 5;
        minTopScore = 0;
      };
    };
  };
}
