{ terminus, config, ... }:
let
  dsh = terminus.exports.deepseek-harness;
  home = "/var/lib/deepseek-harness";
in
{
  age.secrets.deepseek-harness-im = terminus.secrets.secret {
    name = "services/deepseek-harness/im-secrets";
  };

  terminus.deepseekHarness.server.environmentFiles = [ config.age.secrets.deepseek-harness-im.path ];

  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkOverridePatch {
        id = "im";
        config = {
          sources = [
            {
              id = "nokoribi";
              bot = "*";
              writable = true;
            }
          ];
        };
      })
      (dsh.mkInsertPatch {
        patchList = [
          (dsh.mkPatch {
            id = "im-dispatch";
            name = "dsh-im-dispatch";
            config = {
              default = {
                agentPreset = "common-chat";
                provider = "deepseek-official";
                model = "deepseek-flash";
                cwd = "${home}/sandbox";
                delivery = "steer";
                output = "none";
              };
              routes = [ ];
            };
          })
        ];
      })
    ])
  ];
}
