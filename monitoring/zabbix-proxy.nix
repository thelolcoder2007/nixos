{ pkgs, serverAddr, ... }:

let
  zabbixUsername = "zabbix";
in
{
  imports = [
    ../database/postgres.nix
    ../networking/server/HTTP/defaults.nix
    ../networking/server/HTTP/options.nix
  ];

  services = {
    zabbixProxy = {
      enable = true;
      package = pkgs.zabbix74.proxy-pgsql;
      server = serverAddr;
    };
    postgresql = {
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
