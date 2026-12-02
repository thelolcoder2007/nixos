{
  config,
  lib,
  pkgs,
  ...
}:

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
    zabbixWeb = {
      enable = true;
      frontend = "nginx";
      hostname = "mon.${config.networking.domain}";
      database = {
        socket = "/var/run/postgresql/postgresql.sock";
        type = "pgsql";
        name = "zabbix";
        user = zabbixUsername;
      };
      package = pkgs.zabbix74.web;
      nginx.virtualHost = {
        onlySSL = true;
        forceSSL = lib.mkForce false;
        listen = lib.mkForce [
          {
            addr = "0.0.0.0";
            port = 8080;
            ssl = true;
          }
          {
            addr = "[::]";
            port = 8080;
            ssl = true;
          }
        ];
      };
    };
    zabbixServer = {
      enable = true;
      package = pkgs.zabbix74.server-pgsql;
      settings.Timeout = 30;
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
  x.nginx.virtualHosts.${config.services.zabbixWeb.hostname}.localAcmeHost = true;
}
