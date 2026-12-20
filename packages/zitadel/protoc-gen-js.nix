# protoc-gen-js 4.x（上游发布的 linux-x86_64 预编译二进制）。
#
# pinned nixpkgs 自带的 3.21.4 不能用于 ZITADEL v4 的 Console：它生成的
# google-protobuf 代码与 Console 依赖的 4.x 运行时不兼容（Nixpkgs PR #561044）。
# 这里固定上游 release zip 的 sha256（ZITADEL 上游安装脚本也使用同一资产和校验和）。
{
  lib,
  stdenv,
  stdenvNoCC,
  autoPatchelfHook,
  fetchurl,
  unzip,
}:
stdenvNoCC.mkDerivation rec {
  pname = "protoc-gen-js";
  version = "4.0.2";

  src = fetchurl {
    url = "https://github.com/protocolbuffers/protobuf-javascript/releases/download/v${version}/protobuf-javascript-${version}-linux-x86_64.zip";
    hash = "sha256-5LC8LJ/jKiEWfG2EpQ3yHC9AVVL5pu19XoWNksrEbSI=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    unzip
    autoPatchelfHook
  ];

  buildInputs = [ stdenv.cc.cc.lib ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 bin/protoc-gen-js $out/bin/protoc-gen-js
    install -Dm644 LICENSE.md $out/share/licenses/protoc-gen-js/LICENSE.md
    runHook postInstall
  '';

  meta = {
    description = "Protobuf plugin for generating JavaScript code";
    homepage = "https://github.com/protocolbuffers/protobuf-javascript";
    license = [
      lib.licenses.asl20
      lib.licenses.bsd3
    ];
    mainProgram = "protoc-gen-js";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
