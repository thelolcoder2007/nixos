{ inputs, lib, ... }:

let
  presets = import (inputs.steamcmd-servers + "/presets.nix") { inherit lib; };
in
{
  imports = [ ../common.nix ];

  services.steamcmd-servers.servers.satisfactory = lib.recursiveUpdate presets.satisfactory {
    enable = true;
    executableArgs = [
      "-Port 7777"
      "-ReliablePort 8888"
      "-log"
      "-unattended"
    ];
    beta = null; # Because for some fuckass reason steamcmd-servers wants me to run the beta version :(((
    # > beta = "experimental";
    ports = { };
    resources.memoryLimit = "8G";
  };

  networking.firewall = {
    allowedTCPPorts = [
      7777
      8888
    ];
    allowedUDPPorts = [
      7777
    ];
  };
}
