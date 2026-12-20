# ZITADEL v4 服务端（含内嵌 Console）。
#
# 打包思路移植自 Nixpkgs PR #602551，并适配本仓库 pinned nixpkgs（26.11）：
# - 源码、go modules、buf 生成物和 pnpm 依赖的 hash 按当前 pin 的版本固定；
# - 不携带 v2.71.x 直跳 v4 的 step-64 补丁：本仓库先经 v3.4.15 跳板；
# - Console 需要的 protoc-gen-js 4.x 在 pinned nixpkgs 里还是 3.21.4，
#   这里使用 ./protoc-gen-js.nix 打包的上游 4.0.2 预编译插件；
# - 不设置 knownVulnerabilities；该包由本仓库自己维护。
{
  buildGoModule,
  callPackage,
  fetchFromGitHub,
  lib,
  stdenv,

  buf,
  cacert,
  grpc-gateway,
  protoc-gen-connect-go,
  protoc-gen-es,
  protoc-gen-go,
  protoc-gen-go-grpc,
  protoc-gen-validate,
  sass,
  statik,
  versionCheckHook,
}:
let
  version = "4.22.1";
  zitadelRepo = fetchFromGitHub {
    owner = "zitadel";
    repo = "zitadel";
    tag = "v${version}";
    hash = "sha256-B92mbEgu8e6CoFHLL44zayeL0bS3z4W1bUBuyspGlgU=";
  };
  goModulesHash = "sha256-53fKw49mEvJCXTUDsbu3qKvmzTARRKWwJVdz0Ca0nh8=";

  # pinned nixpkgs 的 protoc-gen-js 是 3.21.4，生成代码与 console 依赖的
  # google-protobuf 4.x 运行时不兼容（见 Nixpkgs PR #561044 的验证）。
  protoc-gen-js = callPackage ./protoc-gen-js.nix { };

  buildZitadelProtocGen =
    name:
    buildGoModule {
      pname = "protoc-gen-${name}";
      inherit version;

      src = zitadelRepo;

      proxyVendor = true;
      vendorHash = goModulesHash;

      buildPhase = ''
        go install internal/protoc/protoc-gen-${name}/main.go
      '';

      postInstall = ''
        mv $out/bin/main $out/bin/protoc-gen-${name}
      '';
    };

  protoc-gen-authoption = buildZitadelProtocGen "authoption";
  protoc-gen-zitadel = buildZitadelProtocGen "zitadel";

  # Buf 会从外部仓库下载依赖，用固定输出 derivation 生成代码。
  generateProtobufCode =
    {
      pname,
      version,
      nativeBuildInputs ? [ ],
      bufArgs ? "",
      workDir ? ".",
      outputPath ? null,
      installPhase ? ''
        cp -r ${outputPath} $out
      '',
      hash,
    }:
    stdenv.mkDerivation {
      pname = "${pname}-buf-generated";
      inherit version;

      src = zitadelRepo;

      nativeBuildInputs = nativeBuildInputs ++ [
        buf
        cacert
      ];

      buildPhase = ''
        cd ${workDir}
        HOME=$TMPDIR buf generate ${bufArgs}
      '';

      inherit installPhase;

      outputHashMode = "recursive";
      outputHashAlgo = "sha256";
      outputHash = hash;
    };

  protobufGenerated = generateProtobufCode {
    pname = "zitadel";
    inherit version;
    nativeBuildInputs = [
      grpc-gateway
      protoc-gen-authoption
      protoc-gen-connect-go
      protoc-gen-go
      protoc-gen-go-grpc
      protoc-gen-validate
      protoc-gen-zitadel
    ];
    outputPath = ".artifacts";
    hash = "sha256-QboS6WH5KwCU37av7qWCU/gNkxQj354Q2FrJd9iYw4c=";
  };

  # @zitadel/proto 生成代码，Console 和 Login V2 共用。
  protoPackageGenerated = generateProtobufCode {
    pname = "zitadel-proto-es";
    inherit version;
    nativeBuildInputs = [ protoc-gen-es ];
    workDir = "packages/zitadel-proto";
    bufArgs = "../../proto";
    installPhase = ''
      mkdir $out
      cp -r cjs es types $out
    '';
    hash = "sha256-fqIYTkAeuWSvPYaNafCv3mMZGVT7GnUOLYT418QeG10=";
  };
in
buildGoModule rec {
  pname = "zitadel";
  inherit version;

  src = zitadelRepo;

  nativeBuildInputs = [
    sass
    statik
  ];

  proxyVendor = true;
  vendorHash = goModulesHash;
  subPackages = [ "." ];
  ldflags = [ "-X 'github.com/zitadel/zitadel/cmd/build.version=${version}'" ];

  # 上游 go:generate 直接调用 pnpm sass，这里改回 nixpkgs 的 sass。
  postPatch = ''
    substituteInPlace internal/api/ui/login/static/resources/generate.go \
      --replace-fail "go:generate pnpm sass" "go:generate sass"
  '';

  preBuild = ''
    mkdir -p pkg/grpc
    cp -r ${protobufGenerated}/grpc/github.com/zitadel/zitadel/pkg/grpc/* pkg/grpc
    mkdir -p openapi/v2/zitadel
    cp -r ${protobufGenerated}/grpc/zitadel/ openapi/v2/zitadel

    go generate internal/api/ui/login/static/resources/generate.go
    go generate internal/api/ui/login/statik/generate.go
    go generate internal/notification/statik/generate.go
    go generate internal/statik/generate.go

    mkdir -p apps/docs/content/apis/assets
    go run internal/api/assets/generator/asset_generator.go -directory=internal/api/assets/generator/ -assets=apps/docs/content/apis/assets/assets.mdx

    cp -r ${passthru.console}/* internal/api/ui/console/static
  '';

  doCheck = false;

  installPhase = ''
    mkdir -p $out/bin
    install -Dm755 $GOPATH/bin/zitadel $out/bin/
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  passthru = {
    console = callPackage (import ./console.nix {
      inherit generateProtobufCode version zitadelRepo;
    }) { inherit protoc-gen-js protoPackageGenerated; };

    inherit protoPackageGenerated;
  };

  meta = {
    description = "Identity and access management platform";
    homepage = "https://zitadel.com/";
    downloadPage = "https://github.com/zitadel/zitadel/releases";
    license = [
      lib.licenses.agpl3Only
      # apps/docs, proto
      lib.licenses.asl20
      # packages/zitadel-client, packages/zitadel-proto
      lib.licenses.mit
    ];
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    mainProgram = "zitadel";
    platforms = [ "x86_64-linux" ];
  };
}
