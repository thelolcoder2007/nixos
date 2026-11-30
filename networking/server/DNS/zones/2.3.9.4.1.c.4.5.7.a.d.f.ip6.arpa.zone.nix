{ inputs, ... }:
let
  inherit (inputs.nixpkgs) lib;
  host = hostname: {
    PTR = [ "${hostname}.nlgld.dn42." ];
  };
  fwdConfig = import ./nlgld.dn42.zone.nix { inherit inputs; };
in
{
  SOA = {
    nameServer = "ns.nlgld.dn42.";
    adminEmail = "nlgld@dn42";
    serial = 2026112702;
  };
  TTL = 3600;

  NS = [
    "ns.nlgld.dn42."
  ];
  subdomains = {
    "0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0".subdomains =
      lib.genAttrs'
        (builtins.attrNames (
          lib.filterAttrs (n: v: v ? AAAA && builtins.substring 0 2 n != "ns") fwdConfig.subdomains
        ))
        (
          subdomain:
          lib.nameValuePair (builtins.substring 0 7 (
            inputs.dns.lib.mkIPv6ReverseRecord (builtins.elemAt fwdConfig.subdomains.${subdomain}.AAAA 0)
          )) (host subdomain)
        );
    "*" = host "v6.connected-by"; # fda7:54c1:4932::/48
  };
}
