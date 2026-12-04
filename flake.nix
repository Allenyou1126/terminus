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
    nokoribi-agent.url = "github:Allenyou1126/nokoribi-agent/main";
    nokoribi-bot.url = "github:Allenyou1126/nokoribi-bot/main";
    recado.url = "github:Allenyou1126/recado/master";
  };

  outputs =
    inputs@{ self, nixpkgs, ... }:
    (import ./lib { lib = nixpkgs.lib; }).mkFlake {
      inherit inputs self;

      root = ./.;
      systems = [ "x86_64-linux" ];

      nixpkgs.config.allowUnfree = true;

      secretsDir = ./secrets;

      colmena = {
        enable = true;
        allowApplyAll = false;
      };
    };
}
