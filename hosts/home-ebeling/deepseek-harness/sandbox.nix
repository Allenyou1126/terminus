{ terminus, ... }:
let
  dsh = terminus.exports.deepseek-harness;
in
{
  systemd.tmpfiles.rules = [
    "d /var/lib/deepseek-harness/.dsh/memories 0755 deepseek-harness deepseek-harness 99999y"
  ];

  terminus.deepseekHarness.server.extraPatches = [
    (dsh.mkPatchFile [
      (dsh.mkOverridePatch {
        id = "sandbox-policy";
        name = "@deepseek-ai/dsh-sandbox-policy";
        config = {
          mode = dsh.mkJsExpr "process.env.DSH_PERMISSION_MODE ?? 'workspace-write'";
          workspaceRoot = dsh.mkJsExpr "process.cwd()";
          additionalWritableRoots = [
            "/var/lib/deepseek-harness/.dsh/memories"
          ];
        };
      })
    ])
  ];
}
