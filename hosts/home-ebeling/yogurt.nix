{
  config,
  pkgs,
  terminus,
  ...
}:

{
  age.secrets.yogurt-sign-token = terminus.secrets.secret {
    name = "services/yogurt/sign-token";
    owner = "yogurt";
  };
  age.secrets.yogurt-access-token = terminus.secrets.secret {
    name = "services/yogurt/access-token";
    owner = "yogurt";
  };

  terminus.yogurt = {
    enable = true;

    protocol = {
      uin = 2276254006;
      os = "Linux";
      version = "46494";
      signApiUrl = "https://sign.lagrangecore.org";
      signTokenFile = config.age.secrets.yogurt-sign-token.path;
    };

    milky = {
      http = {
        port = 16473;
        accessTokenFile = config.age.secrets.yogurt-access-token.path;
      };

      preloadContacts = true;
      ffmpeg = pkgs.ffmpeg;
    };
  };
}
