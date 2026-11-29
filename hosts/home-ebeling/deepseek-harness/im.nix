{ terminus, config, ... }:
let
  dsh = terminus.exports.deepseek-harness;
in
{
  age.secrets.deepseek-harness-im = terminus.secrets.secret {
    name = "services/deepseek-harness/im-secrets";
  };

  terminus.deepseekHarness.server.environmentFiles = [ config.age.secrets.deepseek-harness-im.path ];

  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [

    ])
  ];
}
