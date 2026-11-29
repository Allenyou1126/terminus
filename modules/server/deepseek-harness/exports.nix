{ pkgs, lib, ... }:

let
  yaml = pkgs.formats.yaml { };

  mkPatch = { id, name, ... }@row: row;
in
{
  deepseek-harness = {
    mkPatchFile = patchList: (yaml.generate "dsh-patch.yml" patchList);

    mkInsertPatch =
      {
        patchList,
        id ? null,
      }:
      {
        insert = patchList;
      }
      // (lib.mkIf (id != null) { inherit id; });

    mkPatch = mkPatch;

    mkOverridePatch = mkPatch;
  };
}
