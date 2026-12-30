{ config, pkgs, ... }:

{
  imports = [
    ../base/sops.nix
  ];
  sops.secrets."irssi-config" = {
    owner = config.users.users.thomas.name;
    group = config.users.groups.users.name;
    path = "/home/thomas/.irssi/config";
  };
  environment.systemPackages = with pkgs; [ irssi ];
}
