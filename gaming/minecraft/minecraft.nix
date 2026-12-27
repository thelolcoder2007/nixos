{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./options/options.nix
  ];
  services.minecraft-server = {
    enable = true;
    package = pkgs.minecraftServers.vanilla-26-3; # Force minecraft server version
    declarative = true;
    eula = true;
    openFirewall = true;
    jvmOpts = "-Djava.net.preferIPV4stack=false -Djava.net.preferIPv6Addresses=true -Xms1024M -Xmx2048M";
    whitelist = {
      # keep-sorted start
      bitjammer66 = "8b05ee6a-5029-45e1-ad21-bc3fe4668dfe";
      gamemax2007 = "c3b97809-1aba-4c4b-a9f6-06f86a59188c";
      larsdeblaze = "60d1a6e2-792a-4e1c-9ed9-e22c13e18328";
      vladimir1989 = "4471b323-eaac-4112-ae0c-99f9fa0fdb06";
      # keep-sorted end
    };
    ops = [
      {
        name = "gamemax2007";
        uuid = "c3b97809-1aba-4c4b-a9f6-06f86a59188c";
        bypassesPlayerLimit = true;
      }
      {
        name = "bitjammer66";
        uuid = "8b05ee6a-5029-45e1-ad21-bc3fe4668dfe";
        bypassesPlayerLimit = true;
      }
      {
        name = "larsdeblaze";
        uuid = "60d1a6e2-792a-4e1c-9ed9-e22c13e18328";
        bypassesPlayerLimit = true;
      }
      {
        name = "vladimir1989";
        uuid = "4471b323-eaac-4112-ae0c-99f9fa0fdb06";
        bypassesPlayerLimit = true;
      }
    ];
    serverProperties = {
      # keep-sorted start
      allow-flight = true;
      difficulty = "normal";
      gamemode = 0;
      log-ips = true;
      server-port = 25678;
      white-list = true;
      # keep-sorted end
    };
  };
  users.groups.minecraft.members = with config.users.users; [
    minecraft.name
    alloy.name
  ];

  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/minecraft.alloy".text =
    ''
      local.file_match "minecraft" {
        path_targets = [{
          __path__ = "/var/lib/minecraft-ds/logs/latest.log",
          job      = "minecraft",
          host     = "${config.networking.hostName}",
        }]
      }

      loki.source.file "minecraft" {
        targets    = local.file_match.minecraft.targets
        forward_to = [loki.process.minecraft.receiver]
      }

      loki.process "minecraft" {
        // glue stack traces onto the line that caused them
        stage.multiline {
          firstline     = `^\[[^\]]*\d{2}:\d{2}:\d{2}`
          max_wait_time = "3s"
        }

        stage.regex {
          expression = `^\[[^\]]+\] \[[^\]]*/(?P<level>[A-Z]+)\]`
        }

        stage.labels {
          values = { level = "" }
        }

        forward_to = [loki.write.default.receiver]
      }
    '';
}
