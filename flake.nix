{
  outputs = { self, ... }@args:
    let
      inputs = (import ./.tack) { overrides = args.tackOverrides or { }; } // { inherit self; };
      inherit (self) outputs;

      stateVersion = "24.05";
      libx = import ./lib { inherit inputs outputs stateVersion; };

    in {

      darwinConfigurations = {
        # personal
        aquilo = libx.mkDarwin { hostname = "aquilo"; };
        nauvis = libx.mkDarwin { hostname = "nauvis"; };
        catmbp = libx.mkDarwin { hostname = "catmbp"; };

        # work
      };

      nixosConfigurations = {
        proxmox-template = libx.mkNixos {
          hostname = "proxmox-template";
          system = "x86_64-linux";
          modules = [
            ./hosts/nixos/proxmox-template
          ];
        };

        proxmox-builder = libx.mkNixos {
          hostname = "proxmox-builder";
          system = "x86_64-linux";
          modules = [
            inputs.disko.nixosModules.disko
            ./hosts/nixos/proxmox-builder
          ];
        };

        forgejo = libx.mkNixos {
          hostname = "forgejo";
          system = "x86_64-linux";
          modules = [
            ./hosts/nixos/forgejo
          ];
        };
      };

      packages = {
        aarch64-darwin.tack = inputs.tack.packages.aarch64-darwin.default;
        aarch64-linux.tack = inputs.tack.packages.aarch64-linux.default;
        x86_64-darwin.tack = inputs.tack.packages.x86_64-darwin.default;
        x86_64-linux.tack = inputs.tack.packages.x86_64-linux.default;

        aarch64-darwin.nixos-anywhere = inputs.nixos-anywhere.packages.aarch64-darwin.default;
        x86_64-darwin.nixos-anywhere = inputs.nixos-anywhere.packages.x86_64-darwin.default;
        x86_64-linux.nixos-anywhere = inputs.nixos-anywhere.packages.x86_64-linux.default;
      };

      colmena = {
        meta = {
          nixpkgs = import inputs.nixpkgs { system = "x86_64-linux"; };
          specialArgs = {
            inherit inputs outputs stateVersion self;
          };
        };

        defaults = { lib, config, name, ... }: {
          imports = [
            inputs.home-manager.nixosModules.home-manager
          ];
        };

        # wd
        forgejo = { ... }: {
          imports = [ ./hosts/nixos/forgejo ];
          deployment = {
            targetHost = "forgejo.ktz.ts.net";
            targetUser = "root";
            buildOnTarget = true;
            tags = [ "forgejo" ];
          };
        };
        morphnix = import ./hosts/nixos/morphnix;
        nvllama = import ./hosts/nixos/nvllama;

        # test system
        # yeager = nixosSystem "x86_64-linux" "yeager" "alex";
      };

    };

}
