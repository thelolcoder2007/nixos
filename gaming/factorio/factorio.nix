{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  services.factorio = {
    enable = true;
    admins = [ ];
    mods =
      let
        modDir = inputs.factoriomods.outPath;
        modList = lib.pipe modDir [
          builtins.readDir
          (lib.filterAttrs (_: v: v == "regular"))
          builtins.attrNames
          (builtins.filter (lib.hasSuffix ".zip"))
        ];
        validPath =
          modFileName:
          builtins.path {
            path = modDir + "/${modFileName}";
            name = lib.strings.sanitizeDerivationName modFileName;
          };
        modToDrv =
          modFileName:
          pkgs.runCommand "copy-factorio-mods" { } ''
            mkdir $out
            ln -s '${validPath modFileName}' $out/'${modFileName}'
          ''
          // {
            deps = [ ];
          };
      in
      map modToDrv modList;
    loadLatestSave = true;
    openFirewall = true;
    autosave-interval = 10;
    description = "NixOS-based Factorio dedicated server";
    game-name = "NixOS-factorio";
    lan = true;
    bind = "[::]";
    saveName = "nixos-1";
    nonBlockingSaving = true;
    requireUserVerification = true;
  };
  nixpkgs.config.allowUnfree = true;
  systemd.services.factorio.serviceConfig = {
    StateDirectoryMode = "0755";
    UMask = lib.mkForce "0003";
  }; # Allow world-read for log tailing

  x.alloy.logfile."factorio".path = "/var/lib/private/factorio/factorio-current.log";
}
