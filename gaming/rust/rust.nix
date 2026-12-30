{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  presets = import (inputs.steamcmd-servers + "/presets.nix") { inherit lib; };
in
{
  imports = [ ../common.nix ];
  services.steamcmd-servers.servers.rustds = lib.recursiveUpdate presets.rust {
    enable = true;
    executableArgs = [
      "-insecure"
      "+server.port 28015"
      "+server.worldsize 4000"
      "+server.maxplayers 100"
    ];
    resources.memoryLimit = "8G";
  };
  networking.firewall =
    let
      ports = [
        28015
        28016
      ];
    in
    {
      allowedTCPPorts = ports;
      allowedUDPPorts = ports;
    };
  programs.nix-ld = {
    enable = lib.mkForce true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      curl
      icu
      libsodium
      libdecor
      pango
      cairo
      glib
      wayland
      dbus
    ];
  };
}
