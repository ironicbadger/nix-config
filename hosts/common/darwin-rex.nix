{ lib, pkgs, ... }:
let
  rex = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "superlogical-rex";
    version = "1.0.0-2275";

    src = pkgs.fetchurl {
      url = "https://dl.superlogical.com/public/rex-app/stable/Rex-${version}.dmg";
      hash = "sha256-bDkZ7sG1zKglqY/LvMSTadlmOuCRzz7IHbShTUCkbb0=";
    };

    nativeBuildInputs = [ pkgs.undmg ];
    sourceRoot = ".";
    dontConfigure = true;
    dontBuild = true;
    # Preserve the vendor's signed app bundle.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/Applications"
      cp -R Rex.app "$out/Applications/"
      runHook postInstall
    '';

    meta = {
      description = "Rex terminal for macOS";
      homepage = "https://www.superlogical.com/rex";
      license = lib.licenses.unfree;
      platforms = lib.platforms.darwin;
    };
  };
in
{
  environment.systemPackages = [ rex ];
}
