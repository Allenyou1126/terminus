{ ... }:
{
  services.nginx.virtualHosts.nokoribi-bot = {
    forceSSL = true;
    serverName = "nokoribi-bot.allenyou.top";
    locations."/" = {
      proxyPass = "http://192.168.100.60:15156";
      recommendedProxySettings = true;
      # 毛毛图上传的服务端上限是 11 MiB；Nginx 默认 1m 会拒绝。
      extraConfig = "client_max_body_size 16m;";
    };
    sslCertificate = "/var/ssl/allenyou.top.crt";
    sslCertificateKey = "/var/ssl/allenyou.top.key";
  };
}
