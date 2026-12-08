{ lib, host, ... }:

let
  inherit (host)
    vmwareHost
    qemuHost
    ;
  base = {
    # Things netboot hosts get wrong:
    boot.supportedFilesystems.zfs = lib.mkForce false;
    users.users.root.hashedPassword = lib.mkForce null;
    assertions = [
      {
        assertion = !(vmwareHost && qemuHost);
        message = "Configuration Error: One host cannot run on both VMware and QEMU. Please set at most one of the options vmwareHost or qemuHost to true.";
      }
    ];
    boot = {
      initrd.availableKernelModules = [
        "ata_piix"
        "sd_mod"
        "sr_mod"
      ];
      initrd.kernelModules = [ ];
      extraModulePackages = [ ];
    };

    fileSystems."/" = {
      fsType = lib.mkForce "tmpfs";
      device = lib.mkForce "none";
      neededForBoot = true;
    };
  };

  vmwareModules = lib.optionalAttrs vmwareHost {
    virtualisation.vmware.guest.enable = true;
    boot.initrd.availableKernelModules = [
      "vmw_pvscsi"
    ];
  };
  qemuModules = lib.optionalAttrs qemuHost {
    services.qemuGuest.enable = true;
    boot = {
      initrd.availableKernelModules = [
        "uhci_hcd"
        "virtio_pci"
        "virtio_scsi"
        "ahci"
        "xhci_pci"
        "virtio_pci"
        "sr_mod"
        "virtio_blk"
      ];
      kernelModules = [ "kvm-intel" ];
    };
  };

in
base // qemuModules // vmwareModules
