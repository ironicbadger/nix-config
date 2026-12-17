# ironicbadger/nix-config

Personal Nix configuration for Macs, a few NixOS hosts, and Proxmox template
automation. Most day-to-day machines are managed with nix-darwin; Linux hosts
are defined as NixOS flakes.

## Hosts

Darwin configs:

- `aquilo`
- `nauvis`
- `catmbp`

NixOS configs:

- `forgejo`
- `proxmox-builder`
- `proxmox-template`

Colmena also defines deploy targets for `forgejo`, `morphnix`, and `nvllama`.

## Ghostty display sizing

Home Manager writes the shared Ghostty settings from `home/alex.nix`.
To tune Ghostty for a Mac's usual display, add an override inside its
`hosts/darwin/<hostname>/default.nix`. For example, a smaller display could use
these values:

```nix
home-manager.users.alex.programs.ghostty.settings = {
  font-size = 16;
  window-width = 100;
  window-height = 26;
};
```

For a host without a directory, create a `default.nix` containing the override
and importing `../../common/darwin-common-dock.nix` to retain the shared Dock.
Window dimensions are in terminal columns and rows. The overrides are selected
when rebuilding each host and apply to new Ghostty windows after reloading its
configuration.

## New Mac Bootstrap

A new Mac can bootstrap from the public repository without GitHub credentials
or SSH keys. Download the script over HTTPS, then pass the hostname matching a
`darwinConfigurations` entry:

```sh
curl --fail --silent --show-error --location \
  https://raw.githubusercontent.com/ironicbadger/nix-config/main/scripts/darwin/new-mac-bootstrap \
  --output /tmp/new-mac-bootstrap
chmod +x /tmp/new-mac-bootstrap
/tmp/new-mac-bootstrap HOST
```

The script installs Apple's Command Line Tools when needed, Rosetta 2 on Apple
Silicon, the official multi-user Nix distribution, and the selected nix-darwin
configuration. It uses an unauthenticated HTTPS clone at `~/tmp/nix-config` by
default; `NIX_CONFIG_REPO_DIR` and `NIX_CONFIG_REPO_URL` can override that.

The Darwin configuration disables Spotlight's Command-Space shortcut and sets
Desktop & Dock > Click wallpaper to show desktop to "Only in Stage Manager."
Raycast takes over Command-Space the next time it launches with its default
Option-Space hotkey. If Raycast already has a custom hotkey, set Command-Space
in Raycast Settings > General > Raycast Hotkey.

After the first switch, open System Settings > Privacy & Security > Full Disk
Access and add or enable Terminal, Ghostty, and Visual Studio Code. Apple
requires explicit user approval on an unmanaged Mac. Silent grants require an
MDM-delivered PPPC profile.

## Downloaded apps on nauvis

The shared defaults already set `LSQuarantine = false`. Gatekeeper can still
block apps from unidentified developers. On macOS 27.3, `spctl --global-disable`
only reveals the Anywhere option in System Settings.

For a persistent exception covering **all users and downloads on this Mac**,
`just switch` generates a local, unsigned profile. Installing it disables
Gatekeeper assessments and reduces protection against malicious downloads.
To opt in once, run `open /etc/nix-darwin/gatekeeper.mobileconfig` after the
switch. Review and install **Disable Gatekeeper assessments** under System
Settings > General > Device Management. Verify with `spctl --status`.

Nix manages the file only. To undo this, remove the installed profile in
Device Management and check that `spctl --status` reports `assessments enabled`.

## Menu bar on nauvis and aquilo

Both hosts load `hosts/common/darwin-menu-bar.nix`. The iStat Menus 7
settings in `data/menu-bar/istat.json` apply on every switch. The shared
profile shows CPU temperature and Total Power under Sensors, a single
Network item and Weather. Each Mac keeps its own licence, device identity
and location. Check sensor availability when switching to different
hardware. The post-switch snapshot in `data/menu-bar/aquilo.plist` manages
Thaw only.

Nix packages the pinned [NoLive](https://github.com/syscl/NoLive/releases)
arm64 app and manages the `io.nolive.agent` user LaunchAgent on macOS 27.3 and later.
It watches for new Protection Override clients and hides the numbered Live
Activity and fallback icon. Other Live Activities and app permissions stay
unchanged.

After the first `just switch` on each Mac, run `nolive grant` as your normal
user. Approve access to the Universal Access preferences file and the
Control Center preferences folder. Run `nolive status` to check access and
agent state. Skip `nolive install` because Nix already owns the agent.
If a system update brings the icon back, check `nolive status` and
`~/Library/Logs/NoLive.log` before renewing any missing grants. Home Manager
links `~/Applications/NoLive.app` to the same bundle used by the CLI and agent
so the upstream permission dialog can find it. A separate installation at
`/Applications/NoLive.app` takes precedence in upstream's lookup.

The fixed-output package in `pkgs/nolive/default.nix` keeps the upstream
signature and pins the complete installed tree, including the CLI symlink.
Routine Tack updates leave its store path unchanged. To upgrade deliberately,
verify the release ZIP against upstream's SHA256SUMS, bump `version`, and
update `hash` to the recursive hash of the prepared tree. The ZIP checksum
and tree hash are different. A new upstream binary may need fresh grants.

Run `just test-menu-bar` to build both systems, replay iStat writes twice
against temporary plists and verify the signed app and LaunchAgent.
This does not activate either system.

The camera and microphone dots are separate. Apple only supports hiding
them during full-screen use on a secondary external display, following a
[one-time Recovery step](https://support.apple.com/en-us/118449).

## Common Commands

The ShinyMac and LaunchBox modules are disabled in the shared Darwin configuration.
When enabled, they install their apps under `/Applications/Nix Apps`.

The ShinyMac module packages version 1.0.5.
Its package clears quarantine attributes to suppress the first-launch Gatekeeper
warning. On first use, enable ShinyMac in System Settings > Privacy & Security >
Accessibility, then restart the app so it can lock the keyboard and trackpad.

Most commands are wrapped in the `justfile`.

The LaunchBox module packages Nightly 0.1.0 (build 20261101023237).
It requires Apple Silicon and macOS 26 or later.
The package preserves the signed upstream bundle. Use Nix to update it; Sparkle
cannot replace the read-only app in the Nix store. The default launcher shortcut
is Option-Space; complete optional permissions and setup inside the app.

To update, read `https://friendlyventures.github.io/LaunchBox/nightly/latest.json`,
then update the version, build-specific ZIP URL, and SHA-256 hash in
`hosts/common/darwin-launchbox.nix`. Obtain the hash with
`nix store prefetch-file --json URL` and compare it with the upstream `.sha256`
file. Upstream retains only three nightly downloads, so an old pin may stop
working on machines without a cached archive; refresh the pin when that happens.

```sh
just build              # build the current host
just switch             # build, show package changes and switch
just build HOST         # build a specific host
just trace HOST         # build with --show-trace
just update             # update Tack pins and preview the current host
just update nixpkgs     # update one pin and preview the current host
just update-pins        # update pins only, optionally naming specific pins
just gc                 # delete old generations and collect unused paths
```

`just update` and `just switch` use `rom` for build progress. Once the build
succeeds, `dix` compares its packages and store size with `/run/current-system`.
The first run gets `rom` from the host’s pinned Nix packages. Both tools are
included in the resulting system.

`just update` leaves the updated pins on disk and does not activate the build.
Run `just switch` to apply it. Use `just update-pins` when working on a machine
without a local host configuration or when you want to skip the build.

`just gc` removes **all old generations** in the profiles it can manage, then
prints the number of store paths deleted and space freed. It runs one quiet
collection pass and still reports errors.

Mac-specific helpers:

```sh
just mas install        # install configured Mac App Store apps
just mas get            # acquire and install missing Mac App Store apps
```

NixOS and remote helpers:

```sh
just remote ACTION HOST IP
just install IP
```

## Layout

- `flake.nix` - flake entry point and host definitions
- `.tack/pins.toml` and `.tack/pins.lock.json` - dependency declarations and locked sources
- `hosts/common/` - shared Darwin and NixOS modules
- `hosts/darwin/` - per-Mac overrides
- `hosts/nixos/` - NixOS host configs
- `home/` - Home Manager config and dotfiles
- `modules/` - reusable NixOS modules
- `scripts/` - build, switch, install, CI, and Proxmox helpers
- `data/` - static config data used by scripts and modules
- `docs/` - longer notes for specific workflows

## Proxmox Template

The Proxmox template workflow has a dedicated note:

- [Proxmox NixOS template plan](docs/proxmox-template.md)

CI-friendly template stages are available through:

```sh
just ci template-refresh
just ci template-build-temp
just ci template-test-temp
just ci template-promote
just ci template-cleanup
```
