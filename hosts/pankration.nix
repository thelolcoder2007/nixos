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
        macAddress = "00:00:00:00:00:01";
        hostName = "pankration";
        domain = "16.dapperepoging.nl";
        iface = mainIface;
        ipv4Address = "10.0.116.7";
        ipv6Address = "2a07:54c1:4932:116::7";
        defaultGateway = "10.0.116.1";
        defaultGateway6 = {
          address = "fe80::c1c0";
          interface = mainIface;
        };
      };
    in
    [
      # keep-sorted start
      (import ../networking/client/static.nix { conf = staticConf; })
      ../base/base.nix
      ../gaming/factorio/factorio.nix
      ../gaming/mindustry/mindustry.nix
      ../gaming/minecraft/minecraft.nix
      ../gaming/openrct2/openrct2.nix
      ../gaming/openttd/openttd.nix
      ../gaming/rust/rust.nix
      ../gaming/satisfactory/satisfactory.nix
      ../monitoring/alloy.nix
      ../monitoring/zabbix-agent.nix
      ../networking/client/resolv.conf.nix
      ../networking/client/ssh.nix
      ../networking/client/tailscale.nix
      ../networking/server/firewall/default.nix
      # keep-sorted end
    ];
}
