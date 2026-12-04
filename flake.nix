{
  description = "Terminus — Snowveil-inspired NixOS configuration framework";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix/0.18.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    colmena = {
      url = "github:nix-community/colmena/v0.5.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # 应用仓库依赖。这些 flake 在源仓库中不 follow nixpkgs，这里保持同样的
    # 行为，并用具体 rev 固定版本。nokoribi-bot 由 home-ebeling 使用，其余
    # 两个由 hkg-dog-darell 使用。
    nokoribi-agent.url = "github:Allenyou1126/nokoribi-agent/fe1440884f350aea6ea527cdd0277fd98051d3fa";
    nokoribi-bot.url = "github:Allenyou1126/nokoribi-bot/f22cb525f1d7a16a88b27c76b5c606c46598c659";
    recado.url = "github:Allenyou1126/recado/c9432eafb7819f810c05688ff7c9813d41d0a74b";
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    (import ./lib { lib = nixpkgs.lib; }).mkFlake {
      inherit inputs self;

      root = ./.;
      systems = [ "x86_64-linux" ];

      nixpkgs.config.allowUnfree = true;

      # TODO(2026-11-19): openviking 的 [auth] extra 依赖 python-jose 3.5.0，
      # nixpkgs 将其标记为 insecure（CVE-2026-120459：空 HMAC key 可伪造
      # JWT；3.5.0 是上游最新版，暂无修复版本）。等上游发版或 nixpkgs 撤销
      # 标记后删除这个例外。
      nixpkgs.config.permittedInsecurePackages = [ "python3.13-python-jose-3.5.0" ];

      secretsDir = ./secrets;

      colmena = {
        enable = true;
        allowApplyAll = false;
      };
    };
}
