# Yogurt —— 基于 acidify-core 的 QQ 协议端，实现 Milky 协议。
#
# 上游的 npm 主包 @acidify/yogurt 只是用 Node.js 启动平台包的包装器；
# Kotlin/Native 可执行文件在 @acidify/yogurt-<platform>-<arch> 平台包里。
# 这里直接解包 linux-x64 平台包，运行时不依赖 Node.js。
#
# 升级：
#   1. 把下面的 version 改成 npm dist-tag latest（或指定版本）对应的版本号；
#   2. 重新计算 hash：
#        nix store prefetch-file --json \
#          "https://registry.npmjs.org/@acidify/yogurt-linux-x64/-/yogurt-linux-x64-<version>.tgz"
#      把输出里的 hash 填到下面。
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  patchelf,
  zlib,
  libxcrypt,
}:
let
  version = "0.1.0-dev.259";
in
stdenv.mkDerivation {
  pname = "yogurt";
  inherit version;

  # 只取平台包：主包本身不带二进制，离开 Node.js 无法启动。
  src = fetchurl {
    url = "https://registry.npmjs.org/@acidify/yogurt-linux-x64/-/yogurt-linux-x64-${version}.tgz";
    hash = "sha256-DGdz3lBA5Zo9kLG+fAwlVv7mTqQPqnBkyPUu/in/FYk=";
  };

  # npm tarball 顶层目录固定为 package/。
  sourceRoot = "package";

  nativeBuildInputs = [
    autoPatchelfHook
    patchelf
  ];

  buildInputs = [
    # libstdc++.so.6、libgcc_s.so.1
    stdenv.cc.cc.lib
    # libz.so.1
    zlib
    # libcrypt.so.2，见 postPatch
    libxcrypt
  ];

  dontConfigure = true;
  dontBuild = true;

  # 上游未 strip；Kotlin/Native 的异常堆栈依赖二进制里的符号。
  dontStrip = true;

  # 上游在 Ubuntu 上构建，DT_NEEDED 带 libcrypt.so.1；nixpkgs 的 libxcrypt
  # 只提供同 ABI 的 libcrypt.so.2（--enable-obsolete-api=glibc 也不安装
  # .so.1），而该二进制没有任何未定义的 crypt 符号，所以替换 soname 是安全的。
  # 不替换会在启动时报 "libcrypt.so.1: cannot open shared object file"。
  postPatch = ''
    patchelf --replace-needed libcrypt.so.1 libcrypt.so.2 yogurt.kexe
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 yogurt.kexe $out/bin/yogurt
    runHook postInstall
  '';

  meta = {
    description = "QQ protocol backend implementing the Milky protocol, based on Acidify";
    homepage = "https://acidify.ntqqrev.org/";
    downloadPage = "https://www.npmjs.com/package/@acidify/yogurt";
    changelog = "https://github.com/SaltifyDev/yogurt-releases/releases";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "yogurt";
    platforms = [ "x86_64-linux" ];
  };
}
