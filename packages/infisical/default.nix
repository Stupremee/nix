{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  installShellFiles,
}:
let
  version = "0.45.19";
  releases = {
    x86_64-linux = {
      platform = "linux_amd64";
      hash = "sha256-4IOLZJ48v2GpkebqxNmHfsrcvb8jPktemIoekGNIKEg=";
    };
    aarch64-linux = {
      platform = "linux_arm64";
      hash = "sha256-zQ8/hNYnXtsFQYFWhW/D8qG/aOihOuFcX9On45qCo18=";
    };
    aarch64-darwin = {
      platform = "darwin_arm64";
      hash = "sha256-fdR1GnoPuhx5YbYQlM3Kx0XZJYjZP178LgZIpeR1lB0=";
    };
    x86_64-darwin = {
      platform = "darwin_amd64";
      hash = "sha256-0iNMmeQpgcuqWxIkBZWxKECouvs4/gVi8e9eLsQbkDw=";
    };
  };
  release = releases.${stdenv.hostPlatform.system};
in
stdenv.mkDerivation {
  pname = "infisical";
  inherit version;

  src = fetchurl {
    url = "https://github.com/Infisical/cli/releases/download/v${version}/cli_${version}_${release.platform}.tar.gz";
    inherit (release) hash;
  };

  sourceRoot = ".";
  nativeBuildInputs = [
    installShellFiles
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 infisical "$out/bin/infisical"
    installShellCompletion --cmd infisical \
      --bash completions/infisical.bash \
      --fish completions/infisical.fish \
      --zsh completions/infisical.zsh
    installManPage manpages/infisical.1.gz
    runHook postInstall
  '';

  meta = {
    description = "Infisical CLI including Agent Vault proxy";
    homepage = "https://infisical.com";
    license = lib.licenses.mit;
    mainProgram = "infisical";
    platforms = builtins.attrNames releases;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
