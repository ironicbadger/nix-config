default: switch

hostname := if os() == "macos" { `/usr/sbin/scutil --get LocalHostName` } else { `hostname | cut -d "." -f 1` }

[macos]
build role=hostname flags="":
  scripts/darwin/build-system "{{role}}" {{flags}}

[macos]
test-menu-bar:
  scripts/darwin/build-system nauvis
  scripts/darwin/build-system aquilo
  /usr/bin/python3 testing/darwin/menu-bar.py

[macos]
trace role=hostname: (build role "--show-trace")

[macos]
switch:
  @scripts/darwin/switch-system "{{hostname}}"

[linux]
build role=hostname flags="":
  scripts/nixos/build-system "{{role}}" {{flags}}

[linux]
trace role=hostname: (build role "--show-trace")

[linux]
switch:
  @scripts/nixos/switch-system "{{hostname}}"

update *PINS: (update-pins PINS)
  @scripts/build-system "{{hostname}}" --diff

update-pins *PINS:
  @nix run .#tack -- update {{PINS}}

ci *ARGS:
  scripts/ci {{ARGS}}

mas action:
  scripts/darwin/install-mas-apps {{action}}

install IP:
  scripts/nixos/install-remote-vm "{{IP}}"

remote action host ip user="root" build_host="":
  scripts/nixos/remote-rebuild "{{action}}" "{{host}}" "{{ip}}" "{{user}}" "{{build_host}}"

gc:
  @scripts/collect-garbage
