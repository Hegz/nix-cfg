# Flake configuration
{
  description = "Systems configuration flake";

  inputs = {
    # Nixpkgs
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    # You can access packages and modules from different nixpkgs revs
    # at the same time. Here's an working example:
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # Also see the 'unstable-packages' overlay at 'overlays/default.nix'.

    # Pin for the package build of llama-cpp that PrismML uses.
    nixpkgs-llama.url = "github:NixOS/nixpkgs/9bdaf7e8fa56a743abe25ecca9f9ec982901d39a";

    # Home manager
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Nix User Repository
    nur.url = "github:nix-community/NUR";

    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
    nix-minecraft.inputs.nixpkgs.follows = "nixpkgs";

    valheim-server = {
      #url = "github:hamburger1984/valheim-server-flake";
      url = "github:SoarinFerret/valheim-server-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # optional for automatic launch options
    steam-config-nix = {
      url = "github:different-name/steam-config-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Flake to make Rocksmith work
    nixos-rocksmith.url = "github:re1n0/nixos-rocksmith/release";

    # Unlock nvidia GPU FP16 compute
    gpu-unlock = {
      url = "github:Sticzu/nixos-gpu-unlock";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    valheim-server,
    nixos-rocksmith,
    steam-config-nix,
    nur,
    ...
  } @ inputs: let
    inherit (self) outputs;
    # Supported systems for your flake packages, shell, etc.
    systems = [
      "aarch64-linux"
      #"i686-linux"
      "x86_64-linux"
      #"aarch64-darwin"
      #"x86_64-darwin"
    ];

    # Read in secrets
    secrets = builtins.fromJSON (builtins.readFile "${self}/secrets/secrets.json");

    # This is a function that generates an attribute by calling a function you
    # pass to it, with each system as an argument
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    # Your custom packages
    # Accessible through 'nix build', 'nix shell', etc
    # packages = forAllSystems (system: import ./pkgs nixpkgs.legacyPackages.${system});
    # Formatter for your nix files, available through 'nix fmt'
    # Other options beside 'alejandra' include 'nixpkgs-fmt'
    formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.alejandra);

    # Your custom packages and modifications, exported as overlays
    overlays = import ./overlays {inherit inputs;};
    # Reusable nixos modules you might want to export
    # These are usually stuff you would upstream into nixpkgs
    nixosModules = import ./modules/nixos;
    # Reusable home-manager modules you might want to export
    # These are usually stuff you would upstream into home-manager
    homeManagerModules = import ./modules/home-manager;

    # NixOS configuration entrypoints
    # Available through 'nixos-rebuild --flake .#hostname'
    nixosConfigurations = {
      Embiggen = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/Embiggen/configuration.nix
          #inputs.gpu-unlock.nixosModules.default
          #valheim-server.nixosModules.default
          #inputs.nixos-rocksmith.nixosModules.default
          #inputs.steam-config-nix.nixosModules.default
          inputs.home-manager.nixosModules.home-manager
        ];
      };
      cromulent = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/Cromulent/configuration.nix
          inputs.home-manager.nixosModules.home-manager
        ];
      };
      HePhaestus = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/HePhaestus/configuration.nix
          inputs.home-manager.nixosModules.home-manager
        ];
      };
      SecUnit = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/SecUnit/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
      MCP = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/MCP/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
      GeoDude = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/GeoDude/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
      GeoGames = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/GeoGames/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };

      Lenny = nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/Lenny/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
      BackuPi = nixpkgs.lib.nixosSystem {
        #system = "aarch64-linux";
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/BackuPi/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };

      MoBius = nixpkgs.lib.nixosSystem {
        #system = "aarch64-linux";
        specialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main nixos configuration file <
          ./nixos/MoBius/configuration.nix
          home-manager.nixosModules.home-manager
        ];
      };
    };

    # Standalone home-manager configuration entrypoint
    # Available through 'home-manager --flake .#your-username@your-hostname'
    homeConfigurations = {
      "adam@Embiggen" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/adam.nix
        ];
      };
      "adam@GeoGames" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/adam.nix
        ];
      };

      "adam@MCP" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/adam.nix
        ];
      };
      "adam@SecUnit" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/adam.nix
        ];
      };
      "adam@BackuPi" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.aarch64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/adam.nix
        ];
      };
      "afairbrother@cromulent" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/afairbrother.nix
        ];
      };
      "afairbrother@HePhaestus" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/afairbrother.nix
        ];
      };
      "afairbrother@Lenny" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/afairbrother.nix
        ];
      };
      "afairbrother@MoBius" = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux; # Home-manager requires 'pkgs' instance
        extraSpecialArgs = {inherit inputs outputs secrets;};
        modules = [
          # > Our main home-manager configuration file <
          ./home-manager/afairbrother.nix
        ];
      };
    };
  };
}
