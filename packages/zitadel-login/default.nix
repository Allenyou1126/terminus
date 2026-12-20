# ZITADEL Login V2（独立部署的 Next.js 登录前端）。
#
# 打包思路参考 Nixpkgs PR #561044；版本与 ../zitadel 保持一致，复用其源码和
# @zitadel/proto 生成代码。构建时 next/font/google 会尝试从 Google Fonts
# 下载 Lato，这里改用 nixpkgs 的 lato 字体（见 login-use-local-lato-font.patch）。
{
  callPackage,
  fetchPnpmDeps,
  lib,
  stdenv,

  lato,
  makeWrapper,
  nodejs,
  pnpm_10,
  pnpmConfigHook,
}:
let
  pnpm = pnpm_10;
  zitadel = callPackage ../zitadel/default.nix { };
in
stdenv.mkDerivation (finalAttrs: {
  pname = "zitadel-login";
  inherit (zitadel) src version;

  strictDeps = true;
  __structuredAttrs = true;

  pnpmWorkspaces = [
    "@zitadel/client"
    "@zitadel/login"
    "@zitadel/proto"
  ];
  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs)
      pname
      version
      src
      pnpmWorkspaces
      ;
    inherit pnpm;
    fetcherVersion = 4;
    hash = "sha256-qwRuo0XQvB/mwBDlKbw3XUcy3m8+exaICHFuf47o9g0=";
  };

  nativeBuildInputs = [
    makeWrapper
    nodejs
    pnpm
    pnpmConfigHook
  ];

  env = {
    NODE_OPTIONS = "--max-old-space-size=8192";
    NEXT_PUBLIC_BASE_PATH = "/ui/v2/login";
    NEXT_TELEMETRY_DISABLED = "1";
  };

  patches = [ ./login-use-local-lato-font.patch ];

  postPatch = ''
    mkdir -p 'apps/login/src/app/(login)/fonts'
    install -m644 ${lato}/share/fonts/lato/Lato-{Regular,Bold,Black}.ttf \
      'apps/login/src/app/(login)/fonts/'
  '';

  preBuild = ''
    cp -r ${zitadel.protoPackageGenerated}/* packages/zitadel-proto/
    chmod -R u+w packages/zitadel-proto
  '';

  # 上游 apps/login/project.json 的 build 目标依赖 @zitadel/client 的构建。
  buildPhase = ''
    runHook preBuild

    pushd packages/zitadel-client
    pnpm run build
    popd

    pushd apps/login
    pnpm run build
    popd

    runHook postBuild
  '';

  # 与上游 Dockerfile 相同：从 standalone bundle 根目录运行 apps/login/server.js。
  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/zitadel-login
    cp -r apps/login/.next/standalone/. $out/share/zitadel-login/

    makeWrapper ${lib.getExe' nodejs "node"} $out/bin/zitadel-login \
      --chdir $out/share/zitadel-login \
      --add-flags $out/share/zitadel-login/apps/login/server.js

    runHook postInstall
  '';

  meta = {
    description = "Login V2 frontend for the ZITADEL identity and access management platform";
    homepage = "https://zitadel.com/";
    downloadPage = "https://github.com/zitadel/zitadel/releases";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    mainProgram = "zitadel-login";
    platforms = [ "x86_64-linux" ];
  };
})
