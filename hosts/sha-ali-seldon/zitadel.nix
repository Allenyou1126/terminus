{
  config,
  terminus,
  pkgs,
  self,
  ...
}:
{
  age.secrets.zitadel-master-key = terminus.secrets.secret {
    name = "services/zitadel/master-key";
    owner = "zitadel";
  };

  age.secrets.zitadel-secret-settings = terminus.secrets.secret {
    name = "services/zitadel/secret-config";
    owner = "zitadel";
  };

  age.secrets.zitadel-login-env = terminus.secrets.secret {
    name = "services/zitadel/login-env";
  };

  services.zitadel = {
    enable = true;
    package = self.packages.${pkgs.stdenv.hostPlatform.system}.zitadel;
    masterKeyFile = config.age.secrets.zitadel-master-key.path;
    extraSettingsPaths = [ config.age.secrets.zitadel-secret-settings.path ];
    tlsMode = "external";
    openFirewall = false;
    settings = {
      Port = 39999;
      Database.postgres = {
        Database = "zitadel";
        Host = "127.0.0.1";
        Port = 5432;
        User.SSL.Mode = "disable";
        Admin.SSL.Mode = "disable";
      };
      ServicePing.Enabled = false;
      DefaultInstance.Features.LoginV2.Required = true;
      ExternalDomain = "auth.allenyou.top";
      ExternalPort = 443;
      ExternalSecure = true;
      TLS.Enabled = false;
    };
  };

  terminus.zitadelLogin = {
    enable = true;
    environmentFile = config.age.secrets.zitadel-login-env.path;
  };

  services.nginx.virtualHosts.zitadel = {
    forceSSL = true;
    serverName = "auth.allenyou.top";
    locations."/ui/v2/login" = {
      proxyPass = "http://127.0.0.1:${toString config.terminus.zitadelLogin.port}";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
    locations."/" = {
      proxyPass = "http://127.0.0.1:39999";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
    sslCertificate = "/var/ssl/allenyou.top.crt";
    sslCertificateKey = "/var/ssl/allenyou.top.key";
  };
}
