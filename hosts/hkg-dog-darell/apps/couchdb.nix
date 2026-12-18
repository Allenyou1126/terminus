{ terminus, config, ... }:

{
  age.secrets.couchdb = terminus.secrets.secret {
    name = "services/couchdb";
    owner = "couchdb";
    group = "couchdb";
  };

  services.couchdb = {
    enable = true;
    extraConfig = {
      couchdb = {
        file_compression = "snappy";
        maintenance_mode = false;
        single_node = true;
        max_document_size = 50000000;
      };
      chttpd = {
        enable_cors = true;
        require_valid_user_except_for_up = true;
        require_valid_user = true;

        max_http_request_size = 4294967296;
      };
      cors = {
        credentials = true;
        origins = "*";
      };
    };
    extraConfigFiles = [ config.age.secrets.couchdb.path ];
  };

  services.nginx.virtualHosts.couchdb = {
    forceSSL = true;
    serverName = "couchdb.allenyou.wang";
    locations."/" = {
      proxyPass = "http://127.0.0.1:5984";
      proxyWebsockets = true;
      recommendedProxySettings = true;
    };
    sslCertificate = "/var/ssl/allenyou.wang.crt";
    sslCertificateKey = "/var/ssl/allenyou.wang.key";
  };
}
