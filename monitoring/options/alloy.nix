{ config, lib, ... }:

{
  options.x.alloy.logfile =
    let
      inherit (lib) mkOption types;
    in
    mkOption {
      default = { };
      example = lib.literalExpression ''
        {
          "grafana".path = "/var/lib/grafana/data/log/grafana.log";
        };
      '';
      type = types.attrsOf (
        types.submodule (
          { name, ... }: {
            options = {
              name = mkOption {
                type = types.str;
                default = name;
                defaultText = lib.literalExpression "<name>";
                description = "Name of this log file entry. Defaults to the submodule name";
              };
              path = mkOption {
                type = types.str;
                description = "Path to the file to tail";
              };
              extraConfig = mkOption {
                type = types.str;
                default = "";
                description = "Extra config to add.";
              };
            };
          }
        )
      );
    };

  config.environment.etc = lib.genAttrs' (builtins.attrValues config.x.alloy.logfile) (
    cfg:
    lib.nameValuePair "${lib.removePrefix "/etc/" config.services.alloy.configPath}/${cfg.name}.alloy" {
      text = ''
        local.file_match "${cfg.name}" {
          path_targets = [{
            __path__ = "${cfg.path}",
            job      = "${cfg.name}",
            host     = "${config.networking.hostName}",
          }]
        }
      ''
      + lib.optionalString (cfg.extraConfig == "") ''
        loki.source.file "${cfg.name}" {
          targets    = local.file_match.${cfg.name}.targets
          forward_to = [loki.write.default.receiver]
        }
      ''
      + cfg.extraConfig;
    }
  );
}
