{ config, lib, ... }:
# Alloy the client

{
  imports = [
    ./options/alloy.nix
  ];
  services.alloy.enable = true;

  systemd.services.alloy.serviceConfig = {
    # Do NOT run Alloy as DynamicUser since I want to give it access to logs without having them be world-readable
    # Instead, run it as its own user and group
    DynamicUser = lib.mkForce false;
    User = config.users.users.alloy.name;
    Group = config.users.groups.alloy.name;
  };

  users = {
    groups.alloy.members = with config.users.users; [ alloy.name ];
    users.alloy = {
      group = config.users.groups.alloy.name;
      isSystemUser = true;
    };
  };

  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/00-config.alloy".text =
    ''
      loki.source.journal "journal" {
        forward_to = [loki.write.default.receiver]
        labels     = { job = "systemd-journal", host = "${config.networking.hostName}" }
      }
      loki.write "default" {
        endpoint {
          url = "https://loki.16.dapperepoging.nl:3443/loki/api/v1/push"
          tls_config {
            ca_file = "${../base/dapperepoging-new.crt}"
          }
        }
      }
    '';
}
