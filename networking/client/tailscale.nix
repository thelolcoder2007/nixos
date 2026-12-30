{
  config,
  lib,
  mainIface,
  ...
}:
let
  ipv4Blocks = lib.flatten (
    map (iface: config.networking.interfaces.${iface}.ipv4.addresses) (
      builtins.attrNames config.networking.interfaces
    )
  );
  ipv4Addresses = map (addresses: addresses.address) ipv4Blocks;
  ipv6Blocks = lib.flatten (
    map (iface: config.networking.interfaces.${iface}.ipv6.addresses) (
      builtins.attrNames config.networking.interfaces
    )
  );
  ipv6Addresses = map (addresses: addresses.address) ipv6Blocks;

  advertisedRoutes = builtins.concatStringsSep "," (
    (lib.optionals (lib.any (x: x) (map (ip: lib.hasPrefix "10.0.111." ip) ipv4Addresses)) [
      "10.0.111.0/24"
    ])
    ++ (lib.optionals (lib.any (x: x) (map (ip: lib.hasPrefix "10.0.116." ip) ipv4Addresses)) [
      "10.0.116.0/24"
    ])
    ++ (lib.optionals (lib.any (x: x) (map (ip: lib.hasPrefix "172.23.99." ip) ipv4Addresses)) [
      "172.20.0.0/14"
      "172.31.0.0/16"
    ])
    ++ (lib.optionals (lib.any (x: x) (
      map (ip: lib.hasPrefix "2a07:54c1:4932:111:" ip) ipv6Addresses
    )) [ "2a07:54c1:4932:111::/64" ])
    ++ (lib.optionals (lib.any (x: x) (
      map (ip: lib.hasPrefix "2a07:54c1:4932:116:" ip) ipv6Addresses
    )) [ "2a07:54c1:4932:116::/64" ])
    ++ (lib.optionals (lib.any (x: x) (map (ip: lib.hasPrefix "fda7:54c1:4932:" ip) ipv6Addresses)) [
      "fd00::/8"
    ])
  );
in
{

  boot.kernel.sysctl."net.ipv6.conf.${mainIface}.accept_ra" = "2";

  services.tailscale = {
    enable = true;
    disableTaildrop = true;
    extraSetFlags = [
      "--advertise-exit-node"
      "--accept-dns=false"
      "--advertise-routes"
      advertisedRoutes
      "--ssh"
    ];
    useRoutingFeatures = "server";
    openFirewall = true;
  };
  networking.firewall = {
    allowedUDPPorts = [ config.services.tailscale.port ];
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
  };

  systemd.services.tailscaled.serviceConfig.Environment = [
    "TS_DEBUG_FIREWALL_MODE=nftables" # I believe you're not allowed to do this in production, but I do more things that I should not do in prod so idc
  ];
}
