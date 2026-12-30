{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib) mkOption mkEnableOption types;
  cfg = config.x.nginx.virtualHosts;
  clientScript = pkgs.writeShellScript "client.sh" ''
    # Kioubit Certificate Authority client script
    # Adapted for NixOS by Erents (AS4242423842)
    VERSION="2.1.0-NIXOS"

    set -eu

    ENDPOINT="https://dn42.g-load.eu/utilityAPI/ca/v2/request"
    TOKEN_FILE="''${TOKEN_FILE:-token.txt}"
    KEY_FILE="''${KEY_FILE:-server.key}"
    CERT_FILE="''${CERT_FILE:-signed.crt}"

    die() {
        code=$1
        shift
        printf 'Error: %s\n' "$*" >&2
        exit "$code"
    }

    performRequest() {
      csr_data="$1"

      [ -n "$csr_data" ] || die 1 "CSR data is empty."

      if [ ! -f "$TOKEN_FILE" ]; then
        die 2 "Token file '$TOKEN_FILE' is missing. Generate it once on the webpage and save it as '$TOKEN_FILE'"
      fi

      api_token=$(cat "$TOKEN_FILE")

      exit_code=0
      result=$(printf "%s" "$api_token" | ${lib.getExe pkgs.curl} \
              --silent --connect-timeout 15 --max-time 60 \
              -w '|%header{x-client-notice}|%{http_code}' \
              "$ENDPOINT" --form "token=<-" \
              --form-string "csr=$csr_data" \
              --form-string "client_version=$VERSION") || exit_code=$?

      if [ "$exit_code" -ne 0 ]; then
            die 1 "Request failed (curl exit code $exit_code)."
      fi

      http_code=''${result##*"|"}
      result=''${result%"|"*}
      notice=''${result##*"|"}
      result=''${result%"|"*}

      # Gracefully handle older curl versions
      case $notice in
          "" | *"%header"* | *"{x-client-notice}"*) notice= ;;
      esac

      if [ -n "$notice" ]; then
          printf 'NOTICE: %s\n' "$notice" >&2
      fi

      case $http_code in
            2??) ;;
            *)
                die 1 "Remote message:" "$result"
                ;;
      esac

      printf '%s\n' "$result" > signed.crt
    }


    sign_existing_csr() {
      csr_path="$1"
      if [ ! -f "$csr_path" ]; then
        echo "Certificate signing request (CSR) missing. It needs to be present under the filename '$csr_path'"
        echo "You can generate a CSR using this command:"
        echo 'openssl req -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -keyout server.key -out request.csr -subj "/CN=your-domain.dn42" -addext "subjectAltName = DNS:your-domain.dn42, DNS:*.your-domain.dn42"'
        exit 2
      fi

      printf "Requesting signature for CSR...\n"
      csr_content=$(cat "$csr_path")
      performRequest "$csr_content"
      printf 'Success. Signed certificate saved to: %s\n' "$CERT_FILE"
    }

    get_certificate() {
      domain="$1"
      case "$domain" in *"*"*)
        die 1 "The entered domain contains '*'. This script will already generate a wildcard certificate by default."
      esac

      printf 'Generating private key and CSR for: [%s, *.%s]. ' "$domain" "$domain" >&2
      printf "To customize SANs, create a custom CSR and use 'sign_csr'.\n" >&2
      csr_content=$(${lib.getExe pkgs.openssl} req -nodes -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -keyout server.key -out - -subj "/CN=''${domain}" -addext "subjectAltName = DNS:''${domain}, DNS:*.''${domain}" 2>/dev/null)

      printf "Requesting signature for CSR...\n"
      performRequest "$csr_content"
      printf 'Success. Private key saved to: %s | Signed certificate saved to: %s\n' "$KEY_FILE" "$CERT_FILE"
    }

    print_usage() {
        cat << EOF
    Usage: $0 <command> [argument]

    Commands:
      get_certificate <domain.dn42>     Generate a new key and request a cert (includes wildcard SAN).
      sign_csr [path_to_csr]            Sign an existing CSR (default: request.csr).

    Options:
      -h, --help                        Show this help message.
      -V, --version                     Show script version.

    Environment Variables:
      TOKEN_FILE   Path to your token file (default: token.txt)
      KEY_FILE     Path for generated private key (default: server.key)
      CERT_FILE    Path for signed certificate (default: signed.crt)

    Script version: v''${VERSION}
    EOF
    }

    while [ "$#" -gt 0 ]; do
        case $1 in
            -h | --help | help)
                print_usage
                exit 0
                ;;
            -V | --version)
                printf 'v%s\n' "$VERSION"
                exit 0
                ;;
            --)
                shift
                break
                ;;
            -*)
                print_usage >&2
                die 2 "Unknown option: '$1'"
                ;;
            *)
                break
                ;;
        esac
    done

    if [ "$#" -eq 0 ]; then
        print_usage >&2
        exit 2
    fi

    cmd=$1
    shift

    case $cmd in
        get_certificate)
            [ "$#" -ge 1 ] || die 2 "Domain argument missing."
            [ "$#" -le 1 ] || die 2 "Unexpected extra argument(s); use 'sign_csr' for multi-domain certs."
            get_certificate "$1"
            ;;
        sign_csr)
            [ "$#" -le 1 ] || die 2 "Unexpected extra argument(s)."
            sign_existing_csr "''${1:-request.csr}"
            ;;
        *)
            print_usage >&2
            die 2 "Unknown command: '$cmd'"
            ;;
    esac
  '';
in
{
  options.x.nginx.virtualHosts = mkOption {
    type = types.attrsOf (
      types.submodule {
        options = {
          prodHost = mkEnableOption "Use Actalis certs for this host";
          snakeoilHost = mkEnableOption "Use self-signed certificates for this host (WARN: Only one certificate is shared between all vhosts with this option)";
          DN42Host = mkEnableOption "Use Kioubit's DN42 certificates for this host";
          localAcmeHost = mkEnableOption "Use Dapperepoging Internal CA certificates for this host";
        };
      }
    );
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = builtins.all (
            vhost:
            lib.count (x: x) [
              vhost.snakeoilHost
              vhost.prodHost
              vhost.DN42Host
              vhost.localAcmeHost
            ] <= 1
          ) (builtins.attrValues cfg);
          message = "A virtualHost cannot have only have at most one of the following four attributes set to true: snakeoilHost, prodHost, DN42Host, localAcmeHost";
        }
      ];

      sops.secrets = {
        "sslprivatekey" = lib.mkIf (builtins.any (vhost: vhost.snakeoilHost) (builtins.attrValues cfg)) {
          owner = config.users.users.nginx.name;
          group = config.users.groups.nginx.name;
          sopsFile = ./certs/private.key.sops;
          format = "yaml";
          key = "data";
        };
        "acme_env" = lib.mkIf (builtins.any (vhost: vhost.prodHost) (builtins.attrValues cfg)) {
          owner = config.users.users.nginx.name;
          group = config.users.groups.nginx.name;
          sopsFile = ./certs/env-acme.sops;
          format = "yaml";
          key = "data";
        };
      };

      security.acme = {
        acceptTerms = builtins.any (vhost: vhost.prodHost || vhost.localAcmeHost) (builtins.attrValues cfg);
        defaults = lib.mkIf (builtins.any (vhost: vhost.prodHost) (builtins.attrValues cfg)) {
          email = "thomas.erents@gmail.com";
          server = "https://acme-api.actalis.com/acme/directory";
          environmentFile = config.sops.secrets."acme_env".path;
        };
        certs = lib.genAttrs (builtins.attrNames (lib.filterAttrs (_: v: v.localAcmeHost) cfg)) (_: {
          server = "https://certs.16.dapperepoging.nl/acme/acme/directory";
        });
      };
      services.nginx.virtualHosts = lib.genAttrs (builtins.attrNames cfg) (
        vhost:
        {
          http2 = true;
          http3 = lib.mkDefault true;
          http3_hq = lib.mkDefault true;
        }
        // lib.optionalAttrs (cfg.${vhost}.prodHost) {
          # enableACME = true;
          # forceSSL = true;
        }
        // lib.optionalAttrs (cfg.${vhost}.localAcmeHost) {
          enableACME = true;
          forceSSL = lib.mkDefault true;
        }
        // lib.optionalAttrs (cfg.${vhost}.snakeoilHost) {
          forceSSL = lib.mkDefault true;
          sslCertificate = ./certs/certificate.crt;
          sslCertificateKey = config.sops.secrets.sslprivatekey.path;
        }
        // lib.optionalAttrs (cfg.${vhost}.DN42Host) {
          forceSSL = lib.mkDefault true;
          sslCertificate = "/etc/certs/nlgld.dn42/signed.crt";
          sslCertificateKey = "/etc/certs/nlgld.dn42/server.key";
        }
      );
    }

    (lib.mkIf (builtins.any (vhost: vhost.DN42Host) (builtins.attrValues cfg)) {
      sops.secrets."dn42_secret".path = "/run/dn42-cert/token.txt";
      systemd = {
        timers.dn42-cert = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnCalendar = "Weekly";
            Unit = "dn42-cert.service";
          };
        };
        services.dn42-cert = {
          description = "Fetch DN42 Certificate using client.sh";
          after = [
            "network-online.target"
            "sops-nix.service"
          ];
          before = [ "nginx.service" ];
          wants = [ "network-online.target" ];
          serviceConfig = {
            Type = "oneshot";
            WorkingDirectory = "/run/dn42-cert";
            PrivateTmp = true;
          };
          script = ''
            ${lib.getExe' pkgs.coreutils "cp"} ${clientScript} ./client.sh
            ${lib.getExe' pkgs.coreutils "chmod"} +x ./client.sh
            ./client.sh get_certificate nlgld.dn42
            ${lib.getExe' pkgs.coreutils "mkdir"} -p /etc/certs/nlgld.dn42
            ${lib.getExe' pkgs.coreutils "cp"} signed.crt /etc/certs/nlgld.dn42
            ${lib.getExe' pkgs.coreutils "cp"} server.key /etc/certs/nlgld.dn42
            ${lib.getExe' pkgs.coreutils "chmod"} 0600 /etc/certs/nlgld.dn42/*
            ${lib.getExe' pkgs.coreutils "chown"} nginx:nginx /etc/certs/nlgld.dn42/*
            # Something fucky is going on here...
            ${lib.getExe' pkgs.systemd "systemctl"} stop nginx
            ${lib.getExe' pkgs.systemd "systemctl"} start nginx
            exit 0
          '';
        };
      };
    })
  ];
}
