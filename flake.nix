{
  description = "Rust project";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, rust-overlay, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
              overlays = [ rust-overlay.overlays.default ];
            }
          )
        );
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          inherit (pkgs) lib stdenv;
          target = stdenv.hostPlatform.rust.cargoEnvVarTarget;
        in
        {
          default = pkgs.mkShell (
            {
              # The toolchain is the one in rust-toolchain.toml, at the date flake.lock pins.
              packages = [
                (pkgs.rust-bin.fromRustupToolchainFile ./rust-toolchain.toml)
                pkgs.sccache
              ]
              ++ lib.optionals stdenv.isLinux [
                pkgs.clang
                pkgs.mold-wrapped
              ];
              RUSTC_WRAPPER = "sccache";
            }
            # mold only links ELF, so it's Linux only; macOS keeps Apple's linker.
            // lib.optionalAttrs stdenv.isLinux {
              "CARGO_TARGET_${target}_LINKER" = "clang";
              "CARGO_TARGET_${target}_RUSTFLAGS" = "-C link-arg=-fuse-ld=mold";
            }
          );
        }
      );
    };
}
