{ config, pkgs, ... }:
{
  imports = [
    ../../../base/sops.nix
  ];
  sops.secrets."stepca-intermediate-password" = {
    owner = config.users.users.step-ca.name;
    group = config.users.groups.step-ca.name;
  };
  users.users.step-ca.extraGroups = [ "nginx" ];
  services.step-ca = {
    enable = true;
    port = 443;
    address = "[::]";
    openFirewall = true;

    intermediatePasswordFile = config.sops.secrets."stepca-intermediate-password".path;
    settings = {
      root = "/var/lib/step-ca/root/ca.crt";
      crt = "/var/lib/step-ca/im/im.crt";
      key = "/var/lib/step-ca/im/im.key";
      dnsNames = [
        "certs.16.dapperepoging.nl"
      ];

      insecureAddress = ":9001";
      crl = {
        enabled = true;
        generateOnRevoke = false;
        cacheDuration = "1h";
        idpUrl = "http://certs.16.dapperepoging.nl/1.0/crl";
      };

      db = {
        type = "badgerv2";
        dataSource = "/var/lib/step-ca/db";
      };

      authority = {
        disableIssuedAtCheck = false;
        claims = {
          minTLSCertDuration = "5m";
          maxTLSCertDuration = "168h";
          defaultTLSCertDuration = "168h";
          disableRenew = false;
          allowRenewalAfterExpi = false;
        };

        policy.x509 = {
          allow.dns = [
            "*.dapperepoging.nl"
            "*.16.dapperepoging.nl"
          ];
          allowWildcardNames = true;
        };
        enableSSHCA = false;
        provisioners =
          let
            leafTpl = pkgs.writeText "leaf.tpl" ''
              {
                "subject": {{ toJson .Subject }},
                "sans": {{ toJson .SANs }},
                {{- if typeIs "*rsa.PublicKey" .Insecure.CR.PublicKey }}
                "keyUsage": ["keyEncipherment", "digitalSignature"],
                {{- else }}
                "keyUsage": ["digitalSignature"],
                {{- end }}
                "extKeyUsage": ["serverAuth", "clientAuth"],
                "crlDistributionPoints": ["http://certs.16.dapperepoging.nl:9001/1.0/crl"]
              }
            '';
          in
          [
            {
              # https://smallstep.com/docs/step-ca/provisioners/#example-3
              type = "ACME";
              name = "acme";
              forceCN = true;
              challenges = [
                "http-01"
              ];
              options.x509.templateFile = "${leafTpl}";
            }
          ];
      };
      tls = {
        cipherSuites = [
          "TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256"
          "TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256"
        ];
        minVersion = 1.2;
        maxVersion = 1.3;
        renegotiation = false;
      };
    };
  };
  environment.systemPackages = with pkgs; [
    step-cli
    step-kms-plugin
    step-ca
    openssl
  ];
  networking.firewall.allowedTCPPorts = [ 9001 ];
}
