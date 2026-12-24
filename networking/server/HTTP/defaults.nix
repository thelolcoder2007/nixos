{ config, lib, ... }:

{
  services.nginx = {
    enable = true;

    recommendedBrotliSettings = true;
    recommendedGzipSettings = true;
    recommendedOptimisation = true;
    recommendedProxySettings = true;
    recommendedTlsSettings = true;

    # Add Nginx monitoring page
    virtualHosts."localhost" = {
      listenAddresses = [
        "127.0.0.1"
        "[::1]"
      ];
      locations."/basic_status".extraConfig = ''
        stub_status;
        server_tokens on;
        allow 127.0.0.1;
        allow ::1;
        deny all;
      '';
    };
    checkConfig.skips = [
      "version_disclosure"
      "default_server_flag"
      "try_files_is_evil_too"
      "proxy_buffering_off"
      "ssl_ecdh_curve"
    ];
  };
  networking.firewall.allowedTCPPorts =
    let
      cfg = config.services.nginx;
    in
    lib.unique (
      [
        cfg.defaultHTTPListenPort
        cfg.defaultSSLListenPort
      ]
      ++ (map (listenAttr: listenAttr.port) (
        lib.flatten (map (vhost: vhost.listen) (builtins.attrValues config.services.nginx.virtualHosts))
      ))
    );
  environment.etc."${lib.removePrefix "/etc/" config.services.alloy.configPath}/nginx.alloy".text = ''
    local.file_match "nginx" {
      path_targets = [{
        __path__ = "/var/log/nginx/access.log",
        job      = "nginx-access",
        host     = "${config.networking.hostName}",
      },
      {
        __path__ = "/var/log/nginx/error.log",
        job      = "nginx-error",
        host     = "${config.networking.hostName}",
      }]
    }

    loki.source.file "nginx" {
      targets    = local.file_match.nginx.targets
      forward_to = [loki.write.default.receiver]
    }
  '';
  users.groups.nginx.members = [ config.users.users.alloy.name ];
}
