{ jdk25_headless, fetchFromGitHub, makeWrapper, maven }:

maven.buildMavenPackage rec {
  pname = "prometheus-shellyplug-exporter";
  version = "3.3.0";

  src = fetchFromGitHub {
    owner = "easimon";
    repo = "shelly-exporter";
    rev = version;
    hash = "sha256-UXPzeFIs9oBB/fynggzqC4lJsC4AvzYrPGfg/Xyo0Ps=";
  };

  mvnJdk = jdk25_headless;
  mvnHash = "sha256-EZ8amho6G1qaY6wZYthYJdxGbiyD2TjXwPDKZC7FXtM=";
  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    mkdir -p $out/bin $out/share/prometheus-shellyplug-exporter
    install -Dm644 target/shelly-*.jar $out/share/prometheus-shellyplug-exporter

    makeWrapper ${jdk25_headless}/bin/java $out/bin/prometheus-shellyplug-exporter \
      --add-flags "-jar $out/share/prometheus-shellyplug-exporter/shelly-*.jar"
  '';

  patches = [ ./metrics.patch ];

  meta.mainProgram = "prometheus-shellyplug-exporter";

}
