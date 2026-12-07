{ config, pkgs, ... }:

{
  services.tftpd = {
    enable = true;
    path = "/srv/tftp";
  };
  systemd.tmpfiles.rules = [
    "d ${config.services.tftpd.path} 0755 root root -"
    "L ${config.services.tftpd.path}/netboot-generic.pxe - - - - ${pkgs.ipxe}/ipxe.efi"
  ]; # Actually make the directory we're pointing at
  networking.firewall.extraInputRules = ''
    ip saddr 10.0.116.0/24 udp dport 69 accept;
    ip6 saddr 2a07:54c1:4932:116::/64 udp dport 69 accept;
  '';
}
