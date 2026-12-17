{
  config,
  terminus,
  ...
}:

{
  age.secrets.gotify = terminus.secrets.secret {
    name = "services/gotify";
  };

  services.gotify = {
    enable = true;
    environment = {
      GOTIFY_SERVER_PORT = "5135";
      GOTIFY_DATABASE_DIALECT = "postgres";

      GOTIFY_OIDC_ENABLED = "true";
      GOTIFY_OIDC_ISSUER = "https://auth.allenyou.top";
      GOTIFY_OIDC_CLIENTID = "404326307988576454";
      GOTIFY_OIDC_REDIRECTURL = "https://gotify.allenyou.wang/auth/oidc/callback";
      GOTIFY_OIDC_AUTOREGISTER = "true";
      GOTIFY_OIDC_USERNAMECLAIM = "preferred_username";
      GOTIFY_OIDC_GROUPS_CLAIM = "groups";
      GOTIFY_OIDC_GROUPS_USER = "gotify.user";
      GOTIFY_OIDC_GROUPS_ADMIN = "gotify.admin";
      GOTIFY_OIDC_SCOPES = "openid,profile,email,preferred_username,groups";
      GOTIFY_OIDC_AUTO_REDIRECT = "true";
      GOTIFY_OIDC_IDP_NAME = "Allenyou Auth";
      GOTIFY_REGISTRATION = "false";

      GOTIFY_MCP_ENABLED = "true";
    };
    environmentFiles = [
      config.age.secrets.gotify.path
    ];
  };
  services.nginx.virtualHosts.gotify = {
    forceSSL = true;
    serverName = "gotify.allenyou.wang";
    locations."/" = {
      proxyPass = "http://127.0.0.1:5135";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
    sslCertificate = "/var/ssl/allenyou.wang.crt";
    sslCertificateKey = "/var/ssl/allenyou.wang.key";
  };
}
