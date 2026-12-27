{
  terminus,
  config,
  lib,
  ...
}:
let
  dsh = terminus.exports.deepseek-harness;

  servers = {
    hkg-dog-darell = {
      port = 2333;
      user = "allenyou";
    };
    sha-ali-seldon = {
      port = 2333;
      user = "allenyou";
    };
    sha-ali-gaal = {
      port = 2333;
      user = "allenyou";
    };
    lax-rn-riose = {
      port = 2333;
      user = "allenyou";
    };
  };

  hostKeys = [
    "SHA256:w8It70JRNRaaiRlylV1tLqCIq8PfqG/JlYIjUpOQoSI"
    "SHA256:7ZVS8bd+/DuIknVq+hbOgAFrEJF/p8PMbHi7FThCcRM"
    "SHA256:9S6TQUTPJ2uR1eCmMLZBfUWdcpTnHA42Jv0qVbmWqCs"
    "SHA256:ZfE9sfzYy1TZe19U+eDK9B6LcrLfGpsd5L4Ftu4gDGc"
  ];

  mkPerHostConfig =
    name:
    {
      hostName ? "${name}.server.allenyou.wang",
      user,
      port,
      ...
    }:
    ''
      Host ${name}
        HostName ${hostName}
        User ${user}
        Port ${toString port}
    '';

  perHostConfigs = lib.concatStrings (lib.attrValues (lib.mapAttrs mkPerHostConfig servers));

  sshConfigFile = builtins.toFile "dsh-ssh-config" ''
    ${perHostConfigs}
    Host *
      IdentityFile ${config.age.secrets.dsh-ssh-key.path}
      ServerAliveInterval 120
      ServerAliveCountMax 30
      IdentitiesOnly yes
  '';

in
{
  age.secrets.dsh-ssh-key = terminus.secrets.secret {
    name = "services/deepseek-harness/ssh-key";
    owner = "deepseek-harness";
    group = "deepseek-harness";
    mode = "600";
  };
  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkOverridePatch {
        id = "exec-host-policy";
        name = "@deepseek-ai/dsh-exec-host-policy";
        config = {
          style = "parameter";
          parameter = "host";
        };
      })
      (dsh.mkOverridePatch {
        id = "exec-host-ssh-config";
        name = "@deepseek-ai/dsh-exec-host-ssh-config";
        config = {
          file = sshConfigFile;
          ssh = {
            hostKeys = hostKeys;
            node = "node";
          };
        };
      })
    ])
  ];
}
