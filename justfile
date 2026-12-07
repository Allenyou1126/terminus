set shell := ["bash", "-c"]

default:
    @just --list --list-heading "Terminus commands\n"

# Native local deployment: run on the target host.
switch host:
    sudo nixos-rebuild switch --flake .#{{host}}

# Remote Colmena deployment.
apply +filter:
    nix run .#colmena -- apply --on {{filter}}

# Staged remote deployment: activate but keep the old boot default.
test +filter:
    nix run .#colmena -- apply test --on {{filter}}

# Make the new generation the boot default without activating it.
boot +filter:
    nix run .#colmena -- apply boot --on {{filter}}

# Push the new generation to remote host without activating it.
push +filter:
    nix run .#colmena -- apply push --on {{filter}}

# Build new generation for remote hosts.
build filter:
    nix run .#colmena -- build --on {{filter}}

check:
    nix flake check path:. --no-build

discovery:
    nix run .#terminus-discovery

fmt:
    nix fmt

update:
    nix flake update

deploy-key:
    ssh-keygen -t ed25519 -f ~/.ssh/terminus_deploy -C "terminus deploy" -N ""
    @echo "Add ~/.ssh/terminus_deploy.pub to keys/deploy/"
