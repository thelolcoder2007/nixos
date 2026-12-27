{ config, lib, ... }:

{
  imports = [
    ./options/options.nix
  ];
  services.mindustry-server = {
    enable = true;
    openFirewall = true;
  };
  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/mindustry.alloy".text =
    ''
      local.file_match "mindustry" {
        path_targets = [{
          __path__ = "/var/lib/private/mindustry/config/logs/log-*.txt",
          job      = "mindustry",
          host     = "${config.networking.hostName}",
        }]
      }

      loki.source.file "mindustry" {
        targets    = local.file_match.mindustry.targets
        forward_to = [loki.write.default.receiver]
      }
    '';
}
