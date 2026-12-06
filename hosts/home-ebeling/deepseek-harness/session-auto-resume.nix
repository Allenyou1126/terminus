{ terminus, ... }:
let
  dsh = terminus.exports.deepseek-harness;
in
{
  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkOverridePatch {
        id = "session-auto-resume";
        name = "@deepseek-ai/dsh-session-auto-resume";
        config = {
          unsettledPolicy = "resume";
        };
      })
    ])
  ];
}
