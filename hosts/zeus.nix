{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  mainIface = "ens192";
in
{
  _module.args = {
    inherit mainIface;
  };
  imports =
    let
      staticConf = {
        hostName = "zeus";
        domain = "16.dapperepoging.nl";
        iface = mainIface;
        ipv4Address = "10.0.116.5";
        ipv6Address = "2a07:54c1:4932:116::5";
        defaultGateway = "10.0.116.1";
        defaultGateway6 = {
          address = "fe80::c1c0";
          interface = mainIface;
        };
        macAddress = "00:50:56:89:cd:e9";
      };
      staticDN42Conf = {
        iface = "ens224";
        macAddress = "00:50:56:89:50:31";
        ipv4Address = "172.23.99.253";
        ipv4PrefixLength = 27;
        ipv6Address = "fda7:54c1:4932::253";
        ipv4Routes = [
          {
            address = "172.20.0.0";
            prefixLength = 14;
            via = "172.23.99.254";
          }
        ];
        ipv6Routes = [
          {
            address = "fd00::";
            prefixLength = 8;
            via = "fe80::250:56ff:fe89:b7ef"; # Poseidon ens224 fe80 address
          }
        ];
      };
      DNSconf = {
        dnsZones = [
          "6.1.1.0.2.3.9.4.1.c.4.5.7.0.a.2.ip6.arpa."
          "116.0.10.in-addr.arpa."
          "16.dapperepoging.nl."
        ];
        listenPort = 5353;
      };
      DHCPconf = {
        ipv4Config = {
          valid-lifetime = 86400;
          rebind-timer = 43200;
          renew-timer = 7200;
          pool = "10.0.116.130 - 10.0.116.150";
          subnet = "10.0.116.0/24";
          dnsServers = "${
            (builtins.elemAt config.networking.interfaces.${mainIface}.ipv4.addresses 0).address
          }, ${(builtins.elemAt config.networking.interfaces.${mainIface}.ipv6.addresses 0).address}";
          staticRoutes = "10.0.111.0/24 - 10.0.116.1";
          routers = "10.0.116.1";
        };
        ipv6Config.enabled = false; # Don't RA on this subnet, Cerberos already does that
      };
    in
    [
      (import ../networking/server/BOOTPS/dhcp-server.nix {
        inherit (DHCPconf) ipv4Config ipv6Config;
        inherit config inputs lib;
        inherit mainIface;
        interface = "ens192";
      })
      (import ../networking/server/DNS/authoritative.nix {
        conf = DNSconf;
        inherit
          config
          inputs
          lib
          pkgs
          mainIface
          ;
      })

      (import ../networking/client/static.nix {
        iface = "ens224";
        conf = staticDN42Conf;
      })
      # keep-sorted start
      (import ../networking/client/static.nix { conf = staticConf; })
      ../base/base.nix
      ../monitoring/alloy.nix
      ../monitoring/zabbix-agent.nix
      ../networking/client/resolv.conf.nix
      ../networking/client/ssh.nix
      ../networking/client/tailscale.nix
      ../networking/server/ACME/stepca-nginx.nix
      ../networking/server/ACME/stepca.nix
      ../networking/server/BOOTPS/tftp.nix
      ../networking/server/DNS/dnsdist.nix
      ../networking/server/firewall/default.nix
      # keep-sorted end
    ];
}
