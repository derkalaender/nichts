{ ... }: {
  nichts.modules.blender.home = { pkgs, ... }: {
    home.packages = [
      (pkgs.pkgsRocm.blender.override {
        waylandSupport = true;
      })
    ];
  };
}
