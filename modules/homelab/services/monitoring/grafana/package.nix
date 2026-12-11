{ lib, stdenvNoCC, fetchurl, autoPatchelfHook, versionCheckHook }:
stdenvNoCC.mkDerivation rec {
  pname = "grafana";
  version = "13.4.0";

  # Official OSS release, including the frontend built for this server.
  src = fetchurl {
    url =
      "https://dl.grafana.com/grafana/release/${version}/grafana_${version}_47910217634_linux_amd64.tar.gz";
    hash = "sha256-U2SJ/iZ6Fnlper1LOJIj4O06WKlIN1kMpM9CL/6MjSM=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 bin/grafana "$out/bin/grafana"
    mkdir -p "$out/share/grafana"
    cp -r conf public "$out/share/grafana/"
    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];
  meta = {
    homepage = "https://grafana.com/oss/grafana/";
    license = lib.licenses.agpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "grafana";
  };
}
