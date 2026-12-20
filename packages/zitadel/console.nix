{
  generateProtobufCode,
  version,
  zitadelRepo,
}:

{
  stdenv,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpm_10,
  nodejs,

  grpc-gateway,
  protoc-gen-grpc-web,
  protoc-gen-js,
  protoPackageGenerated,
}:

let
  pnpm = pnpm_10;

  # Console 直接使用的 API v1 生成代码。
  protobufGenerated = generateProtobufCode {
    pname = "zitadel-console";
    inherit version;
    nativeBuildInputs = [
      grpc-gateway
      protoc-gen-grpc-web
      protoc-gen-js
    ];
    workDir = "console";
    bufArgs = "../proto --include-imports --include-wkt";
    outputPath = "src/app/proto";
    hash = "sha256-WfYCUSXikcEWaly2ZBZHz/zqg5B6s0Nh82w3kq6LdMA=";
  };

in
stdenv.mkDerivation (finalAttrs: {
  pname = "zitadel-console";
  inherit version;

  src = zitadelRepo;

  pnpmWorkspaces = [ "@zitadel/console..." ];

  pnpmDeps = fetchPnpmDeps {
    inherit (finalAttrs)
      pname
      version
      src
      pnpmWorkspaces
      ;
    inherit pnpm;
    fetcherVersion = 3;
    hash = "sha256-7ATLbJhBXe2BWlM60ZlwA3/1RQelPOQXBcZ0B0tC8rA=";
  };

  nativeBuildInputs = [
    nodejs
    pnpm
    pnpmConfigHook
  ];

  env = {
    CI = true;
    NG_CLI_ANALYTICS = "false";
  };

  buildPhase = ''
    runHook preBuild

    cp -r ${protobufGenerated} console/src/app/proto
    cp -r ${protoPackageGenerated}/* packages/zitadel-proto/
    chmod -R u+w console/src/app/proto packages/zitadel-proto

    pnpm --filter @zitadel/client build
    pnpm --filter @zitadel/console build

    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    cp -r console/dist/console "$out"
    runHook postInstall
  '';
})
