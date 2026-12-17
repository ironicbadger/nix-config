{ lib, fetchzip }:

# Hash the whole installed tree. As long as the name and content stay the
# same, changing nixpkgs cannot change the executable path or its signature.
fetchzip rec {
  pname = "nolive";
  version = "26.12.18";
  url = "https://github.com/syscl/NoLive/releases/download/v${version}/NoLive-v${version}-macos-arm64.zip";
  stripRoot = false;
  hash = "sha256-SmDFIjZygomu8besg+dyLhRMMPNL6F3YBIJUtbkKygQ=";

  # Keep the upstream signed bundle intact. Only add a relative CLI link.
  postFetch = ''
    mkdir -p "$out/Applications" "$out/bin"
    mv "$out/NoLive.app" "$out/Applications/"
    test -x "$out/Applications/NoLive.app/Contents/MacOS/nolive"
    ln -s ../Applications/NoLive.app/Contents/MacOS/nolive "$out/bin/nolive"
  '';

  meta = {
    description = "Hide the macOS Protection Override Live Activity and menu bar icon";
    homepage = "https://github.com/syscl/NoLive";
    license = lib.licenses.gpl3Only;
    platforms = [ "aarch64-darwin" ];
    mainProgram = "nolive";
  };
}
