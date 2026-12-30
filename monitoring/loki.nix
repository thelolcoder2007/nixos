{ config, ... }:
# Loki the server
{
  imports = [
    ../networking/server/HTTP/options.nix
    ../networking/server/HTTP/defaults.nix
  ];
  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      server.http_listen_port = 3100;
      common = {
        path_prefix = "/var/lib/loki";
        replication_factor = 1;
        ring = {
          instance_addr = "127.0.0.1";
          kvstore.store = "inmemory";
        };
      };
      schema_config.configs = [
        {
          from = "2026-12-01";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];
      storage_config.filesystem.directory = "/var/lib/loki/chunks";
    };
  };
  services.nginx = {
    upstreams."LOKI-UPSTREAM".servers = {
      "127.0.0.1:${toString config.services.loki.configuration.server.http_listen_port}" = { };
      "[::1]:${toString config.services.loki.configuration.server.http_listen_port}" = { };
    };
    virtualHosts."loki.16.dapperepoging.nl" = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 3443;
          ssl = true;
        }
        {
          addr = "[::]";
          port = 3443;
          ssl = true;
        }
      ];
      locations."/".proxyPass = "http://LOKI-UPSTREAM";
    };
  };
  x.nginx.virtualHosts."loki.16.dapperepoging.nl".localAcmeHost = true;
  networking.firewall.allowedTCPPorts = [
    config.services.loki.configuration.server.http_listen_port
    (builtins.elemAt config.services.nginx.virtualHosts."loki.16.dapperepoging.nl".listen 0).port
  ];
}
