# exports.nix 在 host 装配前求值一次、所有主机共享，函数只能拿到 lib/inputs/self，
# 没有 pkgs。需要生成 store 文件时用 builtins.toFile：它与 system 无关，产物按内容
# 寻址（多次调用互不覆盖，相同内容自动去重）。lib.generators.toYAML 在 nixpkgs 中
# 以 JSON 输出；YAML 1.2 是 JSON 超集，dsh 的 --patch 解析器可直接读取。
{ lib, ... }:

let
  mkPatch = { id, ... }@row: row;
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

    # 补丁文件以 JSON 生成（nixpkgs 的 lib.generators.toYAML 就是 toJSON），
    # 而 JSON 没有 YAML 的 `!!js` 标签。Loader 把 `{ __jsExpr = "..."; }`
    # 这种对象当成 JS 表达式节点（YAML 的 `!!js` 解析后也是这个形状），
    # 需要运行期按 JS 求值（例如 `process.env.MY_KEY`）的配置值用它包一层。
    mkJsExpr = expr: { __jsExpr = expr; };
  };
}
