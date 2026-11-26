{ pkgs, pkgsPulumi }:
{
  pulumi = pkgs.mkShell {
    name = "pulumi";
    packages = [
      # Pulumi comes from pkgsPulumi (independent nixpkgs pin — see flake.nix)
      pkgsPulumi.pulumi-bin
      pkgsPulumi.pulumiPackages.pulumi-nodejs
      pkgsPulumi.railway

      pkgs.nodejs_22
      pkgs.pnpm
      pkgs.typescript
      pkgs.typescript-language-server
      pkgs.go

      # `gcloud components install` can't write to the Nix store, so the
      # GKE auth plugin (needed by kubectl for GKE clusters) is baked in here
      (pkgs.google-cloud-sdk.withExtraComponents [
        pkgs.google-cloud-sdk.components.gke-gcloud-auth-plugin
      ])
      pkgs.kubectl
    ];
  };
}
