let
  keys = import ./keys.nix;
  fullKeyList = builtins.attrValues keys.hostKeys;
in
{
  # common：所有主机共享的配置。
  "common/oss-nix-cache-config.age".publicKeys = fullKeyList;
  "common/aliyun-cli-config.age".publicKeys = fullKeyList;

  # DN42 Private Key on lax-rn-riose
  "dn42/lax-rn-riose.priv.age".publicKeys = [
    keys.hostKeys.lax-rn-riose
  ]
  ++ keys.adminKeys;
  # h503mc 的 PSK
  "dn42/h503mc_lax-rn-riose.psk.age".publicKeys = [
    keys.hostKeys.lax-rn-riose
  ]
  ++ keys.adminKeys;

  # DN42 Private key on hkg-dog-darell
  "dn42/hkg-dog-darell.priv.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Nexusnet 组网
  # sha-ali-seldon 私钥
  "nexusnet/sha-ali-seldon.priv.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;
  # sha-ali-seldon 与各主机的 PSK
  "nexusnet/lap-fallom_sha-ali-seldon.psk.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;
  "nexusnet/home-hardin_sha-ali-seldon.psk.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;
  "nexusnet/lap-yenner_sha-ali-seldon.psk.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;

  # sha-ali-seldon 运行的 frp 的 Token File
  "services/frp-token.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;

  # Zitadel SSO
  "services/zitadel/master-key.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;
  "services/zitadel/secret-config.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;

  # Grafana 监控
  "services/grafana/db-password.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;
  "services/grafana/secret-key.age".publicKeys = [
    keys.hostKeys.sha-ali-seldon
  ]
  ++ keys.adminKeys;

  # Gotify 通知
  "services/gotify.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Miniflux RSS
  "services/miniflux.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Open WebUI
  "services/open-webui.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # OpenViking 记忆数据库
  "services/openviking.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
    keys.hostKeys.home-ebeling
  ]
  ++ keys.adminKeys;

  # DeepSeek Harness
  "services/deepseek-harness/im-secrets.age".publicKeys = [
    keys.hostKeys.home-ebeling
  ]
  ++ keys.adminKeys;

  # Yogurt QQ Bot protocol
  "services/yogurt/sign-token.age".publicKeys = [
    keys.hostKeys.home-ebeling
  ]
  ++ keys.adminKeys;
  "services/yogurt/access-token.age".publicKeys = [
    keys.hostKeys.home-ebeling
  ]
  ++ keys.adminKeys;

  # Nokoribi Bot
  "services/nokoribi-bot.age".publicKeys = [
    keys.hostKeys.home-ebeling
  ]
  ++ keys.adminKeys;

  # Nokoribi Agent
  "services/nokoribi.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Recado 评论
  "services/recado.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Substore
  "services/sub-store.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Umami
  "services/umami/app-secret.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/umami/database-url.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Vaultwarden
  "services/vaultwarden.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Wakapi
  "services/wakapi.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Waline 评论
  "services/waline.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # Waline 评论 for Zlight106
  "services/waline-zlight106.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # WebDAV Backup
  "services/webdav.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;

  # DoneTick TODO
  "services/donetick/database-password.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/donetick/smtp-password.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/donetick/oauth-secret.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/donetick/s3-access-key.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/donetick/s3-secret.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
  "services/donetick/webhook-signing-secret.age".publicKeys = [
    keys.hostKeys.hkg-dog-darell
  ]
  ++ keys.adminKeys;
}
