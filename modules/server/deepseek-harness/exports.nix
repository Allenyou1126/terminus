# exports.nix 在 host 装配前求值一次、所有主机共享，函数只能拿到 lib/inputs/self，
# 没有 pkgs。需要生成 store 文件时用 builtins.toFile：它与 system 无关，产物按内容
# 寻址（多次调用互不覆盖，相同内容自动去重）。lib.generators.toYAML 在 nixpkgs 中
# 以 JSON 输出；YAML 1.2 是 JSON 超集，dsh 的 --patch 解析器可直接读取。
{ lib, ... }:

let
  mkPatch = { id, name, ... }@row: row;
in
{
  deepseek-harness = {
    mkPatchFile = patchList: builtins.toFile "dsh-patch.yml" (lib.generators.toYAML { } patchList);

    mkInsertPatch =
      {
        patchList,
        id ? null,
      }:
      {
        insert = patchList;
      }
      // lib.optionalAttrs (id != null) { inherit id; };

    mkPatch = mkPatch;

    mkOverridePatch = mkPatch;
  };
}
