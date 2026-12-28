{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    bubblewrap
  ];

  environment.variables.EDITOR = "vim";
}
