{ config, pkgs, ... }:
let
  nolive = pkgs.callPackage ../../pkgs/nolive { };
  app = "${nolive}/Applications/NoLive.app";
  log = "${config.users.users.${config.system.primaryUser}.home}/Library/Logs/NoLive.log";
in
{
  # Only portable preferences. Leave iStat's license, device ID, location,
  # weather provider cache and window geometry on each Mac.
  system.defaults.CustomUserPreferences =
    builtins.fromJSON (builtins.readFile ../../data/menu-bar/istat.json);

  environment.systemPackages = [ nolive ];

  # Upstream's grant command looks in /Applications and ~/Applications.
  # Let Home Manager report a conflict rather than overwrite a manual install.
  home-manager.users.${config.system.primaryUser}.home.file."Applications/NoLive.app".source = app;

  # Keep both the label and arguments stable across nixpkgs updates. A new
  # Nix-built shell wrapper would reload the job on unrelated toolchain changes.
  launchd.user.agents.nolive.serviceConfig = {
    Label = "io.nolive.agent";
    ProgramArguments = [
      "/bin/bash"
      "-c"
      ''
        IFS=. read -r major minor _ <<< "$(/usr/bin/sw_vers -productVersion)"
        [[ $major =~ ^[0-9]+$ && $minor =~ ^[0-9]+$ ]] || exit 0
        if (( 10#$major < 27 || (10#$major == 27 && 10#$minor < 3) )); then
          exit 0
        fi
        /bin/wait4path /nix/store && exec "${app}/Contents/MacOS/nolive" daemon
      ''
    ];
    LimitLoadToSessionType = [ "Aqua" ];
    RunAtLoad = true;
    KeepAlive.SuccessfulExit = false;
    StandardOutPath = log;
    StandardErrorPath = log;
  };
}
