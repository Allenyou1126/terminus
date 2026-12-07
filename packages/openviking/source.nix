# OpenViking 的共享源码固定值：`version` / `src` / Cargo vendor / Python 包集。
#
# Terminus 的 `packages/<name>/default.nix` 一一对应 `packages.<system>.<name>`，
# 所以上游 flake 一次打包出的三个产物在本仓库拆成三个同级目录：
#
# - `../openviking/`   `openviking`：Python 服务端，内嵌 C++17 pybind11 向量引擎，
#                      并预置 `ov`（Rust CLI）与 `ragfs_python`（PyO3 扩展）。
# - `../ov-cli/`       `ov-cli`：Rust CLI 客户端，单独构建后由 package.nix 预置进
#                      Python 包（上游 setup.py 支持 `OV_PREBUILT_BIN_DIR`）。
# - `../ragfs-python/` `ragfs-python`：RAGFS 的 PyO3 绑定，同样预置进 Python 包。
#
# 三个产物共用这里的 `src` 与 Cargo vendor：整个 Rust workspace 只有根目录一个
# Cargo.lock，一次 fetchCargoVendor 覆盖全部 Rust 构建。
#
# 升级步骤（固定输出、可复现）：
#   1. 改下面的 `version`（上游 tag 形如 `v0.5.0`）；
#   2. 重新获取 `src` hash 与 `cargoDeps` hash（`nix build .#openviking` 报
#      hash mismatch 时会给出正确值）；
#   3. 对照上游 pyproject.toml 检查 `package.nix` 里的 PyPI wheel 依赖是否需同步。
{
  fetchFromGitHub,
  fetchurl,
  python3Packages,
  rustPlatform,
}:

let
  version = "0.5.7";

  # 本仓库 pin 的 nixpkgs 里 Python 3.13.14 重构了 `urllib.robotparser`，导致
  # scrapy / courlan 两个包的上游测试失败（Hydra 上同样失败，所以它们不在
  # binary cache 里）。失败只发生在测试里，运行时行为不受影响；为了让
  # openviking 的依赖闭包能构建，只在这个闭包里关掉这两个包的 check —— 不动
  # 仓库全局 overlay，也不影响其他包的测试。nixpkgs 修好这个 robotparser 回归
  # （或本仓库更新 nixpkgs pin）后可以删掉。
  python3Packages' = python3Packages.overrideScope (
    _final: prev: {
      scrapy = prev.scrapy.overridePythonAttrs (_: {
        doCheck = false;
      });
      courlan = prev.courlan.overridePythonAttrs (_: {
        doCheck = false;
      });

      # tree-sitter-language-pack：nixpkgs 的 1.4.1 还是旧 API，没有
      # PackConfig / configure / prefetch，而 0.5.7 的代码解析器在 import 时
      # 就要用它们（grep-ast 也依赖同一个包，因此覆盖整个 Python 包集，避免
      # 闭包里出现两份实现）。版本跟随上游 pyproject 的 ==1.13.3。
      #
      # 注意：该 wheel 的语法库在首次使用时下载到 `$XDG_CACHE_HOME`（与 PyPI
      # 安装行为一致）；离线部署可把 OPENVIKING_TREE_SITTER_CACHE_DIR 指向
      # 预置缓存（见上游 Dockerfile 的做法）。
      tree-sitter-language-pack = prev.buildPythonPackage {
        pname = "tree-sitter-language-pack";
        version = "1.13.3";
        format = "wheel";
        src = fetchurl {
          url = "https://files.pythonhosted.org/packages/6e/f8/bfb863ffd53eb888308ffebeb9f73ed24bda0eac10393b9ec1b6774abe06/tree_sitter_language_pack-1.13.3-cp310-abi3-manylinux_2_34_x86_64.whl";
          hash = "sha256-682PqUNf+Va9gu7qIfSS+yzP79m+kJ/lzeuruJLEsDQ=";
        };
        dependencies = [ prev.tree-sitter ];
        doCheck = false;
      };

      # mcp：nixpkgs 26.11 已升到 2.x，`mcp.server.fastmcp` 变成直接抛
      # ModuleNotFoundError 的占位模块；而 OpenViking 0.5.7 的 pyproject 要求
      # `mcp>=1.27,<2`，`openviking.server.mcp_endpoint` 用的正是旧 API。
      # 这里按上游约束 pin 到 1.30.0（纯 Python wheel），mcp 1.x 需要
      # httpx-sse（2.x 已移除该依赖），一并列出。
      mcp = prev.buildPythonPackage {
        pname = "mcp";
        version = "1.30.0";
        format = "wheel";
        src = fetchurl {
          url = "https://files.pythonhosted.org/packages/f5/f4/e58bc33317c92a0203664daaf00bf6f41166cc0149e5d6870a03f7cd004a/mcp-1.30.0-py3-none-any.whl";
          hash = "sha256-Zm7bUAlQPhBHydYDRqdW+UsmHwXMJiXyPUHHKP/EhNA=";
        };
        dependencies = with prev; [
          anyio
          httpx
          httpx-sse
          jsonschema
          pydantic
          pydantic-settings
          pyjwt
          python-multipart
          sse-starlette
          starlette
          typing-extensions
          typing-inspection
          uvicorn
        ];
        doCheck = false;
      };
    }
  );

  src = fetchFromGitHub {
    owner = "volcengine";
    repo = "OpenViking";
    rev = "v${version}";
    hash = "sha256-Wft82RGhgTLQ8UWd+3USgG9pML11cJucLsyWPkf250o=";
  };

  # 整个 workspace（crates/ov_cli、crates/ragfs、crates/ragfs-python）共用一份
  # Cargo vendor：三者都从根目录 Cargo.lock 解析依赖，因此只需要一个 hash。
  cargoDeps = rustPlatform.fetchCargoVendor {
    inherit src;
    hash = "sha256-GMkV236uAYVZNDP8kQC1BTkO04bTK/Y3yBFInS/DnEE=";
  };
in
{
  inherit
    version
    src
    cargoDeps
    ;
  python3Packages = python3Packages';
}
