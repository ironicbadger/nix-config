{ lib, ... }:
{
  imports = [
    ../../common/darwin-common-dock.nix
    ../../common/darwin-menu-bar.nix
  ];

  # Disable the PROLED XDR lid logo for all users.
  system.activationScripts.defaults.text = lib.mkAfter ''
    /usr/bin/defaults write com.apple.CoreBrightness LEBacklightMode -int 0
  '';
}
