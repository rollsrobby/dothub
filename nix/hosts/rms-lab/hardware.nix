{ inputs, ... }:
{
  flake.nixosModules.rmsLabHardware =
    { modulesPath, ... }:
    {
      imports = [
        inputs.nixos-hardware.nixosModules.framework-desktop-amd-ai-max-300-series
        (modulesPath + "/installer/scan/not-detected.nix")
      ];

      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "thunderbolt"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];
      boot.kernelModules = [ "kvm-amd" ];
      boot.extraModulePackages = [ ];

      nixpkgs.hostPlatform = "x86_64-linux";
      hardware.cpu.amd.updateMicrocode = true;
      hardware.enableRedistributableFirmware = true;
    };
}
