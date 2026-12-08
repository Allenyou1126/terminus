{
  lib,
  stdenv,
  fetchurl,
  unzip,
}:
let
  version = "0.4.39";

  platform = stdenv.hostPlatform.system;

  src = fetchurl {
    url =
      if platform == "x86_64-linux" then
        "https://github.com/certimate-go/certimate/releases/download/v${version}/certimate_v${version}_linux_amd64.zip"
      else if platform == "aarch64-linux" then
        "https://github.com/certimate-go/certimate/releases/download/v${version}/certimate_v${version}_linux_arm64.zip"
      else if platform == "x86_64-darwin" then
        "https://github.com/certimate-go/certimate/releases/download/v${version}/certimate_v${version}_darwin_amd64.zip"
      else if platform == "aarch64-darwin" then
        "https://github.com/certimate-go/certimate/releases/download/v${version}/certimate_v${version}_darwin_arm64.zip"
      else
        throw "不支持的平台: ${platform}";
    hash = "sha256-skyiLF330w9YtIRukP5CRvkOGquVQ+3Au+p+LMUWyvg=";
  };

in
stdenv.mkDerivation {
  pname = "certimate";
  inherit version src;

  nativeBuildInputs = [ unzip ];

  unpackPhase = ''
    unzip ${src}
  '';
  installPhase = ''
    mkdir -p $out/bin
    mv certimate $out/bin
  '';
  meta = {
    description = "Open-source self-hosted SSL certificate ACME tool";
    homepage = "https://github.com/certimate-go/certimate";
    license = lib.licenses.mit;
    mainProgram = "certimate";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  };
}
