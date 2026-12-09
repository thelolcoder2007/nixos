{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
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
    "d ${config.services.tftpd.path} 0755 thomas users -"
    "L ${config.services.tftpd.path}/netboot-generic.pxe - - - - ${pkgs.ipxe}/ipxe.efi"
  ]
  ++ map (
    host: "L ${config.services.tftpd.path}/netboot-${host}.pxe - - - - ${pxes.${host}}/ipxe.efi"
  ) (builtins.attrNames pxes);

  networking.firewall.extraInputRules = ''
    ip saddr 10.0.116.0/24 udp dport 69 accept;
    ip6 saddr 2a07:54c1:4932:116::/64 udp dport 69 accept;
  '';

  services.nginx.virtualHosts."tftp.16.dapperepoging.nl".locations."/".root =
    config.services.tftpd.path;
}
