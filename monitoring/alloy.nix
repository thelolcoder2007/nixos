{ config, lib, ... }:
# Alloy the client

{
  services.alloy.enable = true;
  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/config.alloy".text =
    ''
      loki.source.journal "journal" {
        forward_to = [loki.write.default.receiver]
        labels     = { job = "systemd-journal", host = "${config.networking.hostName}" }
      }
      loki.write "default" {
        endpoint {
          url = "https://loki.16.dapperepoging.nl:3443/loki/api/v1/push"
          tls_config {
            ca_file = "${../base/dapperepoging.crt}"
          }
        }
      }
    '';
}
