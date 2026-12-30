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
        macAddress = "00:50:56:89:84:42";
        hostName = "hera";
        domain = "16.dapperepoging.nl";
        iface = mainIface;
        ipv4Address = "10.0.116.8";
        ipv6Address = "2a07:54c1:4932:116::8";
        defaultGateway = "10.0.116.1";
        defaultGateway6 = {
          address = "fe80::c1c0";
          interface = mainIface;
        };
      };
    in
    [
      (import ../monitoring/zabbix-proxy.nix {
        serverAddr = "10.0.111.8";
        serverHost = "";
        inherit
          config
          inputs
          lib
          pkgs
          ;
      })
      # keep-sorted start
      (import ../networking/client/static.nix { conf = staticConf; })
      ../base/base.nix
      ../monitoring/alloy.nix
      ../monitoring/grafana.nix
      ../monitoring/loki.nix
      ../monitoring/zabbix-agent.nix
      ../networking/client/resolv.conf.nix
      ../networking/client/ssh.nix
      ../networking/client/tailscale.nix
      ../networking/server/firewall/default.nix
      # keep-sorted end
    ];
}
