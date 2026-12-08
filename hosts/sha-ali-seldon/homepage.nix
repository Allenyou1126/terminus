{ ... }:

{
  services.nginx.virtualHosts.homepage = {
    root = "/var/www/html";
    serverName = "allenyou.top";
    extraConfig = ''
      ssl_client_certificate ${./aliyun-cdn-client-cert.crt};
      ssl_verify_client on;
    '';
    forceSSL = true;
    locations."/" = {
      tryFiles = "$uri $uri/ =404";
      index = "index.html";
    };
    sslCertificate = "/var/ssl/allenyou.top.crt";
    sslCertificateKey = "/var/ssl/allenyou.top.key";
  };
}
