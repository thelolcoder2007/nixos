{ ... }:

{
  imports = [
    ./options/options.nix
  ];
  services.mindustry-server = {
    enable = true;
    openFirewall = true;
  };
  x.alloy.logfile."mindustry".path = "/var/lib/private/mindustry/config/logs/log-*.txt";
}
