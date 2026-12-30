{
  config,
  nichts,
  ...
}:
{
  imports = [ ./disko.nix ];

  nichts.entities.hosts.shika = {
    users = [ "marvin" ];

    module =
      {
        pkgs,
        lib,
        ...
      }:
      {
        imports = [
          ./sops.nix
          ./backup.nix
        ]
        ++ (with nichts.lib.units.nixos; [
          desktop
          gaming
          tailscale
          comfyui
          llama
          vr
          hardware-amdgpu
          hardware-unfree
          minecraft
          docker
          kubernetes-tools
          btrfs
        ]);

        # Disk configuration via disko
        inherit (config.flake.diskoConfigurations.shika) disko;

        # Additional hardware config via facter
        hardware.facter.reportPath = ./facter.json;

        programs.wireshark.enable = true;

        environment.systemPackages = with pkgs; [
          # TODO: re-enable once the newer-rustc build fix lands; see
          # https://github.com/NixOS/nixpkgs/issues/607981 and
          # https://github.com/NixOS/nixpkgs/pull/607987.
          # rquickshare
          colord
          mergerfs
        ];

        programs.fuse.userAllowOther = true;
        fileSystems."/archive" = {
          noCheck = lib.mkForce true; # Disable fsck on mergerfs
          depends = [
            "/mnt/archive1"
            "/mnt/archive2"
          ];
        };
        nichts.btrfs.fileSystems = [
          "/"
          "/projects"
          "/games"
          "/mnt/archive1"
          "/mnt/archive2"
        ];

        # Models directory with correct permissions and no CoW for better performance
        systemd.tmpfiles.rules = [
          "d /models 0755 marvin users -"
          "h /models - - - - +C"
        ];

        boot.tmp.useTmpfs = true;

        # Nuvoton NCT6687D Super-I/O sensors (fans, PWM, board temps)
        boot.kernelModules = [ "nct6683" ];

        services.open-webui = {
          enable = false; # TODO: currently broken, see: https://github.com/NixOS/nixpkgs/issues/523304
        };

        # Brother Printer
        services.udev.extraRules = ''
          # Brother Printer
          SUBSYSTEM=="usb", ATTRS{idVendor}=="04f9", TAG+="uaccess"

          # GPUs
          # /dev/dri/igpu -> 7800X3D
          SUBSYSTEM=="drm", KERNEL=="card*", SUBSYSTEMS=="pci", ATTRS{vendor}=="0x1002", KERNELS=="0000:10:00.0", SYMLINK+="dri/igpu"
          # /dev/dri/dgpu -> RX 9070 XT
          SUBSYSTEM=="drm", KERNEL=="card*", SUBSYSTEMS=="pci", ATTRS{vendor}=="0x1002", KERNELS=="0000:03:00.0", SYMLINK+="dri/dgpu"
        '';

        # environment.sessionVariables = {
        #   # Prefer iGPU for Desktop
        #   KWIN_DRM_DEVICES = "/dev/dri/igpu:/dev/dri/dgpu";
        # };

        system.stateVersion = "25.11";
      };
  };
}
