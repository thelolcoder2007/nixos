{ config, ... }:
{
  imports = [
    ./vert-sh-pkg/options.nix
    ../networking/server/HTTP/defaults.nix
    ../networking/server/HTTP/options.nix
  ];
  services = {
    vert-sh.enable = true;

    nginx.virtualHosts."vert.16.dapperepoging.nl" = {
      root = config.services.vert-sh.package;
      locations."/" = {
        index = "index.html";
        tryFiles = "$uri $uri/ /index.html";
      };
    };
  };
  x.nginx.virtualHosts."vert.16.dapperepoging.nl".localAcmeHost = true;
}
