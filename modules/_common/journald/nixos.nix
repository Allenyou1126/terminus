{ lib, ... }:
{
  # 当前 nixpkgs 的 journald 配置入口是 services.journald.settings.Journal
  # （旧的 services.journald.extraConfig 已被移除）；
  # 每项用 mkDefault，主机可直接覆盖单个键，例如 SystemMaxUse = "2G"。
  # Storage=persistent 才会把日志写到 /var/log/journal，SystemMaxUse 才有意义。
  services.journald.settings.Journal = {
    Storage = lib.mkDefault "persistent";
    SystemMaxUse = lib.mkDefault "256M";
    SystemKeepFree = lib.mkDefault "512M";
    RuntimeMaxUse = lib.mkDefault "32M";
    MaxRetentionSec = lib.mkDefault "2weeks";
  };
}
