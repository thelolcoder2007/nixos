{
  config,
  lib,
  ...
}:

{
  imports = [
    ../base/sops.nix
    ../database/postgres.nix
  ];
  sops.secrets = lib.genAttrs [ "grafana_secret_key" "grafana_admin_password" ] (_: {
    owner = config.users.users.grafana.name;
    restartUnits = [ "grafana.service" ];
  });
  security.acme = {
    acceptTerms = true;
    defaults.email = "thomas.erents@gmail.com";
    certs."grafana.16.dapperepoging.nl" = {
      group = "grafana";
      reloadServices = [ "grafana.service" ];
      server = "https://certs.16.dapperepoging.nl/acme/acme/directory";
      webroot = "/var/lib/acme/acme-challenge";
    };
  };
  services.postgresql = {
    ensureUsers = [
      {
        name = "grafana";
        ensureDBOwnership = true;
      }
    ];
    ensureDatabases = [
      "grafana"
    ];
  };
  services.grafana = {
    enable = true;
    openFirewall = true;
    settings = {
      database = {
        host = "/var/run/postgresql";
        type = "postgres";
        user = "grafana";
      };
      security = {
        admin_password = "$__file{${config.sops.secrets."grafana_admin_password".path}}";
        secret_key = "$__file{${config.sops.secrets."grafana_secret_key".path}}";
      };
      server = {
        domain = "grafana.16.dapperepoging.nl";
        http_addr = "0.0.0.0";
        protocol = "h2";
        enable_gzip = true;
        cert_file = "${config.security.acme.certs."grafana.16.dapperepoging.nl".directory}/fullchain.pem";
        cert_key = "${config.security.acme.certs."grafana.16.dapperepoging.nl".directory}/key.pem";
      };
    };
  };
  # Make sure thet ACME can happen with `--nginx` and not with `--standalone`
  services.nginx.virtualHosts."grafana.16.dapperepoging.nl".locations = {
    "/" = {
      return = "301 https://$host$request_uri:${toString config.services.grafana.settings.server.http_port}";
    };
    "^~ /.well-known/acme-challenge/" = {
      root = "/var/lib/acme/acme-challenge";
      extraConfig = ''
        auth_basic off;
        auth_request off;
      '';
    };
  };
  users.groups.grafana.members = with config.users.users; [ alloy.name ];
  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/grafana.alloy".text =
    ''
      local.file_match "grafana" {
        path_targets = [{
          __path__ = "/var/lib/grafana/data/log/grafana.log",
          job      = "grafana-logging",
          host     = "${config.networking.hostName}",
        }]
      }

      loki.source.file "grafana" {
        targets    = local.file_match.grafana.targets
        forward_to = [loki.write.default.receiver]
      }
    '';
}
