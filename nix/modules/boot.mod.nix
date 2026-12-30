{ inputs, ... }: {
  nichts.modules.boot.nixos = {
    # Use limine by default
    boot.loader = {
      efi.canTouchEfiVariables = true;

      limine = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = true; # Anti-Lockout: uses the standard EFI path install of relying on EFI vars, which may be wiped on firmware updates.
        enableEditor = false; # Otherwise, can easily get root
        validateChecksums = true; # Verify integrity
        panicOnChecksumMismatch = true;
        maxGenerations = 10; # For GC
      };
    };
  };

  nichts.modules.secureboot.nixos = {
    # TODO
  };

  nichts.modules.desktop-boot.nixos = { pkgs, ... }: {
    imports = [ inputs.bootvine.nixosModules.default ];

    boot = {
      # Use latest kernel for better hardware support
      kernelPackages = pkgs.linuxPackages_latest;

      # Reduced wait time
      loader.timeout = 1;

      # Keep kernel messages from before bootvine starts to errors.
      consoleLogLevel = 3;

      loader.limine.extraConfig = ''
        quiet: yes
      '';

      # Less log output
      kernelParams = [
        "quiet"
        "boot.shell_on_fail"
        "udev.log_priority=3"
        "rd.systemd.show_status=auto"
      ];

      # Dirty Frag mitigation
      # See https://github.com/V4bel/dirtyfrag/blob/master/README.md
      # TODO remove me once fixed upstream (no CVE yet)
      blacklistedKernelModules = [
        "esp4"
        "esp6"
        "rxrpc"
      ];
    };

    # Boot splash
    services.bootvine.enable = true;
  };
}
