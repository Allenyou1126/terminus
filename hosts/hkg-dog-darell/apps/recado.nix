{
  config,
  inputs,
  terminus,
  ...
}:

{
  imports = [ inputs.recado.nixosModules.default ];

  age.secrets.recado-master-key = terminus.secrets.secret {
    name = "services/recado/master-key";
  };
  age.secrets.recado-database-url = terminus.secrets.secret {
    name = "services/recado/database-url";
  };

  services.recado = {
    enable = true;
    origin = "https://recado.allenyou.wang";
    listenAddress = "127.0.0.1";
    port = 28993;

    databaseUrlFile = config.age.secrets.recado-database-url.path;
    masterKeyFile = config.age.secrets.recado-master-key.path;

    oidc = {
      issuer = "https://auth.allenyou.top";
      clientId = "392035304413937458";
      createClaim = "groups";
      createValue = "recado.OWNER";
      allowAdditionalAudiences = true;
    };

    trustedProxies = [
      "127.0.0.1/32"
    ];
  };
  services.nginx.virtualHosts.recado = {
    forceSSL = true;
    serverName = "recado.allenyou.wang";
    locations."/" = {
      proxyPass = "http://127.0.0.1:28993";
      recommendedProxySettings = true;
    };
    sslCertificate = "/var/ssl/allenyou.wang.crt";
    sslCertificateKey = "/var/ssl/allenyou.wang.key";
  };
}
