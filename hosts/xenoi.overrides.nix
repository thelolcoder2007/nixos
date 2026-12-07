{ lib, ... }:

let
  ip_addr4 = "10.0.116.1";
in
{
  services.udev.extraRules = ''
    SUBSYSTEM=="net", ACTION=="add", KERNELS=="0000:01:00.0", NAME="ens192"
    SUBSYSTEM=="net", ACTION=="add", KERNELS=="0000:02:00.0", NAME="ens224"
  '';
  networking = {
    hostName = lib.mkForce "xenoi";
    interfaces.ens192 = lib.mkForce {
      macAddress = "52:54:00:b1:03:62";
      ipv6.addresses = [
        {
          address = "2a07:54c1:4932:116::125";
          prefixLength = 64;
        }
      ];
      ipv4 = {
        addresses = [
          {
            address = "10.0.116.125";
            prefixLength = 24;
          }
        ];
        routes = [
          {
            address = "10.0.111.0";
            prefixLength = 24;
            via = ip_addr4;
          }
        ];
      };
    };
    defaultGateway.address = lib.mkForce ip_addr4;
    defaultGateway6.address = lib.mkForce "fe80::c1c0";
  };
  boot.initrd.systemd.emergencyAccess = true; # Because I fuck up sometimes
  imports = [
    ../convert/vert-sh.nix
    ../convert/vertd.nix
    ../networking/client/tailscale.nix
  ];
}
