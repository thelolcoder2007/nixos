{
  config,
  inputs,
  lib,
  interface ? "ens224",
  ipv4Config,
  ipv6Config ? {
    enabled = false;
  },
  mainIface,
  ...
}:
{
  networking = {
    dhcpcd.denyInterfaces = [
      interface
    ];
  };
  services = {
    kea.dhcp4 = {
      enable = true;
      settings = {
        inherit (ipv4Config) valid-lifetime rebind-timer renew-timer;
        interfaces-config.interfaces = [
          interface
        ];
        lease-database = {
          name = "/var/lib/kea/dhcp4.leases";
          persist = true;
          type = "memfile";
        };
        subnet4 = [
          {
            id = 1;
            pools = [
              {
                inherit (ipv4Config) pool;
              }
            ];
            inherit (ipv4Config) subnet;
            reservations =
              lib.mapAttrsToList
                (hostname: hw-address: {
                  inherit hw-address;
                  option-data = [
                    {
                      name = "tftp-server-name";
                      code = 66;
                      data = "tftp.16.dapperepoging.nl";
                    }
                    {
                      name = "boot-file-name";
                      code = 67;
                      data = "tftp://tftp.16.dapperepoging.nl/netboot-${hostname}.pxe";
                    }
                  ];
                })
                (
                  lib.genAttrs (builtins.attrNames inputs.self.nixosConfigurations) (
                    host: inputs.self.nixosConfigurations.${host}.config.networking.interfaces.${mainIface}.macAddress
                  )
                );
            option-data = [
              {
                name = "domain-name-servers";
                code = 6;
                data = ipv4Config.dnsServers;
              }
              {
                code = 15;
                name = "domain-name";
                data = config.networking.domain;
              }
              {
                name = "tftp-server-name";
                code = 66;
                data = "tftp.16.dapperepoging.nl";
              }
              {
                name = "boot-file-name";
                code = 67;
                data = "tftp://tftp.16.dapperepoging.nl/netboot-generic.pxe";
              }
            ]
            ++ (lib.optionals (ipv4Config ? routers) [
              {
                name = "routers";
                code = 3;
                data = ipv4Config.routers;
              }
            ])
            ++ (lib.optionals (ipv4Config ? staticRoutes) [
              {
                name = "classless-static-route";
                code = 121;
                data = ipv4Config.staticRoutes;
              }
            ]);
          }
        ];
      };
    };

    radvd =
      let
        convertRoutes =
          routes:
          if routes == [ ] then
            ""
          else
            lib.concatMapStringsSep "\n" (route: ''
              route ${route} {
              	AdvRoutePreference medium;
               	AdvRouteLifetime ${toString ipv6Config.routeLifetime};
              };
            '') routes;
        convertRDNSS =
          rdnsservers:
          if rdnsservers == [ ] then
            ""
          else
            lib.concatMapStringsSep "\n" (server: ''
              RDNSS ${server} {
              	AdvRDNSSLifetime ${toString ipv6Config.RDNSSLifetime};
              };
            '') rdnsservers;
      in
      {
        enable = ipv6Config.enabled;
        config = ''
          interface ${interface} {
              AdvSendAdvert on;
              AdvDefaultLifetime ${toString (ipv6Config.defaultRouteLifetime or 0)};

              prefix ${ipv6Config.prefix} {
                  AdvOnLink on;
                  AdvAutonomous on;
              };
              ${convertRoutes ipv6Config.routes or [ ]}
              ${convertRDNSS ipv6Config.RDNSServers or [ ]}
          };
        '';
      };
  };
}
