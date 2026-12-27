{ config, lib, ... }:

{
  nixpkgs.config.permittedInsecurePackages = [
    "olm-3.2.16"
  ];
  imports = [
    ../networking/server/HTTP/defaults.nix
    ../networking/server/HTTP/options.nix
  ];
  services.maubot = {
    enable = true;
    settings = {
      homeservers."dapperepoging.nl".url = "https://matrix.dapperepoging.nl";
      admins = {
        "erents" = "$2b$12$CfwiGatn.xmfDaKnGzKZAOO0ALlk/Z0jDNviBofYpIRzDHTuwXFgC";
        "root" = "";
      };
    };
    plugins =
      with config.services.maubot.package.plugins;
      allOfficialPlugins
      ++ [
        # keep-sorted start
        choose
        giphy
        hasswebhookbot
        hateheif
        invite
        join
        metric
        random-quote
        tex
        timer
        # keep-sorted end
      ];
  };
  services.nginx.virtualHosts."maubot.16.dapperepoging.nl" = {
    locations."${config.services.maubot.settings.server.ui_base_path}" = {
      proxyPass = "http://127.0.0.1:${toString config.services.maubot.settings.server.port}$request_uri";
      proxyWebsockets = true;
    };
  };
  x.nginx.virtualHosts."maubot.16.dapperepoging.nl".snakeoilHost = true;

  users.groups.maubot.members = with config.users.users; [ alloy.name ];
  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/maubot.alloy".text =
    ''
      local.file_match "maubot" {
        path_targets = [{
          __path__ = "/var/lib/maubot/maubot.log",
          job      = "maubot",
          host     = "${config.networking.hostName}",
        }]
      }

      loki.source.file "maubot" {
        targets    = local.file_match.maubot.targets
        forward_to = [loki.write.default.receiver]
      }
    '';

}
