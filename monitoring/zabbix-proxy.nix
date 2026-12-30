{
  inputs,
  lib,
  pkgs,
  serverAddr ? "", # serverAddr: IP address of the Zabbix server
  serverHost ? "", # Alternatively, the hostname of the Zabbix server
  ...
}:

{
  imports = [
    ../database/postgres.nix
    ../networking/server/HTTP/defaults.nix
    ../networking/server/HTTP/options.nix
  ];

  assertions = [
    {
      assertion =
        (lib.count (x: x == "") [
          serverAddr
          serverHost
        ]) == 1;
      message = "Exactly one of serverAddr or serverHost must be defined.";
    }
    {
      assertion = serverHost == "" || inputs.self.nixosConfigurations ? ${serverHost};
      message = "serverHost '${serverHost}' is not defined in this flake.";
    }
  ];

  services = {
    zabbixProxy =
      let
        server =
          if serverAddr == "" then # ServerAddr is not defined, pull it from serverHost
            (builtins.elemAt
              inputs.self.nixosConfigurations.${serverHost}.config.networking.interfaces.ens192.ipv4.addresses
              0
            ).address
          else
            serverAddr;
      in
      {
        enable = true;
        package = pkgs.zabbix74.proxy-pgsql;
        inherit server;
      };
    postgresql =
      let
        zabbixUsername = "zabbix";
      in
      {
        ensureUsers = [
          {
            name = zabbixUsername;
            ensureDBOwnership = true;
          }
        ];
        ensureDatabases = [
          zabbixUsername
        ];
      };
  };
}
