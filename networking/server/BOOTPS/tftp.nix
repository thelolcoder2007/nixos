{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  # netboot variant of every host: kernel + initrd (system included) + generated iPXE script
  netboots =
    lib.genAttrs
      (builtins.filter (name: name != "zeus") (builtins.attrNames inputs.self.nixosConfigurations))
      (
        host:
        let
          sys = inputs.self.nixosConfigurations.${host}.extendModules {
            modules = [
              "${pkgs.path}/nixos/modules/installer/netboot/netboot-minimal.nix"
              {
                boot.supportedFilesystems.zfs = lib.mkForce false;
                users.users.root.hashedPassword = lib.mkForce null;
              }
            ];
          };
        in
        pkgs.symlinkJoin {
          name = "netboot-${host}";
          paths = with sys.config.system.build; [
            netbootRamdisk
            kernel
            netbootIpxeScript
          ];
        }
      );

  pxes = lib.genAttrs (builtins.attrNames inputs.self.nixosConfigurations) (
    host:
    pkgs.ipxe.override {
      embedScript =
        let
          script = pkgs.writeText "${host}.ipxe" ''
            #!ipxe
            dhcp
            chain http://tftp.16.dapperepoging.nl/${host}/netboot.ipxe
          '';
        in
        script;
    }
  );
in
{
  imports = [
    ../HTTP/defaults.nix
    ../HTTP/options.nix
  ];
  services.tftpd = {
    enable = true;
    path = "/srv/tftp";
  };
  systemd.tmpfiles.rules = [
    "d ${config.services.tftpd.path} 0755 root root -"
    "L ${config.services.tftpd.path}/netboot-generic.pxe - - - - ${pkgs.ipxe}/ipxe.efi"
  ]
  ++ map (
    host: "L ${config.services.tftpd.path}/netboot-${host}.pxe - - - - ${pxes.${host}}/ipxe.efi"
  ) (builtins.attrNames pxes)
  ++ map (host: "L ${config.services.tftpd.path}/${host} - - - - ${netboots.${host}}") (
    builtins.attrNames netboots
  );

  networking.firewall.extraInputRules = ''
    ip saddr 10.0.116.0/24 udp dport 69 accept;
    ip6 saddr 2a07:54c1:4932:116::/64 udp dport 69 accept;
  '';

  services.nginx.virtualHosts."tftp.16.dapperepoging.nl".locations."/".root =
    config.services.tftpd.path;
}
