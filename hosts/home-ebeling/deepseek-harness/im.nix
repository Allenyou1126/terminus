{ terminus, ... }:
let
  dsh = terminus.exports.deepseek-harness;
in
{
  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkOverridePatch {
        id = "im-session-commands";
        name = "@deepseek-ai/dsh-im-session-commands";
        config = {
          allow = "all";
          passthrough = [
            "compact"
          ];
          resettable = [
            "dispatcher"
            "im-dispatch"
          ];
        };
      })
      (dsh.mkOverridePatch {
        id = "im";
        name = "@deepseek-ai/dsh-im";
        config = {
          media.source = {
            internal = true;
          };
        };
      })
      (dsh.mkOverridePatch {
        id = "im-connector-qq";
        name = "@deepseek-ai/dsh-im-connector-qq";
        config = {
          markdown = true;
          keyboard = true;
        };
      })
      (dsh.mkInsertPatch {
        patchList = [
          (dsh.mkPatch {
            id = "im-session-approval";
            name = "dsh-im-session-approval";
            onTimeout = "rejected";
          })
        ];
      })
    ])
  ];
}
