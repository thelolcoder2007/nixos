{
  config,
  pkgs,
  ...
}:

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
  ];
  networking.firewall.extraInputRules = ''
    ip saddr 10.0.116.0/24 udp dport 69 accept;
    ip6 saddr 2a07:54c1:4932:116::/64 udp dport 69 accept;
  '';

  services.nginx.virtualHosts."tftp.16.dapperepoging.nl".locations."/".root =
    config.services.tftpd.path;
}
