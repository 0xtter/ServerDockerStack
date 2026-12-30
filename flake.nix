{
  description = "Self-hosted Docker stack (Traefik, media, monitoring, apps) as a NixOS module";

  outputs =
    { self }:
    {
      nixosModules.default = import ./nix/module.nix self;
    };
}
