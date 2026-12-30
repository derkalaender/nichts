{ inputs, ... }: {
  # Allow running all kinds of non-nix software

  nichts.overlays = [
    inputs.nix-alien.overlays.default
    (final: prev: {
      # flit-core 4 dropped [tool.flit.metadata], which vaa still uses, and deal
      # still asks for flit_core<4. Pin both to the packaged 3.x line.
      # TODO: drop once https://github.com/NixOS/nixpkgs/issues/607761 is fixed
      # (upstream PR: https://github.com/NixOS/nixpkgs/pull/609096).
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (pyfinal: pyprev: {
          vaa = pyprev.vaa.override { flit-core = pyfinal.flit-core_3; };
          deal = pyprev.deal.override { flit-core = pyfinal.flit-core_3; };
        })
      ];
    })
  ];

  nichts.modules.compat.nixos = { pkgs, ... }: {
    programs.nix-ld = {
      enable = true;
      # Steam contains most necessary libraries. See https://wiki.nixos.org/wiki/FAQ#I've_downloaded_a_binary,_but_I_can't_run_it,_what_can_I_do?
      libraries = pkgs.steam-run.args.multiPkgs pkgs;
    };

    environment.systemPackages = [ pkgs.nix-alien ];
  };

  # Graphical environments get flatpaks as well
  nichts.modules.desktop-compat.nixos = {
    services.flatpak.enable = true;
  };
}
