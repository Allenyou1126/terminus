{ terminus, config, ... }:

{
  age.secrets.deepseek-harness-im = terminus.secrets.secret {
    name = "services/deepsee-harness/im-secrets";
  };

  terminus.deepseekHarness.server.environmentFiles = [ config.age.secrets.deepseek-harness-im ];

  terminus.deepseekHarness.server.extraPatches = [
    (terminus.deepseek-harness.mkPatchFile [

    ])
  ];
}
