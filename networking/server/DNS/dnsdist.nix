{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  sops.secrets = {
    dnsdist-apikey.restartUnits = [ "dnsdist.service" ];
    dnsdist-setkey.restartUnits = [ "dnsdist.service" ];
  };

  systemd.services.dnsdist.serviceConfig.LoadCredential = [
    "apikey:${config.sops.secrets.dnsdist-apikey.path}"
    "setkey:${config.sops.secrets.dnsdist-setkey.path}"
  ];
  services = {
    dnsdist = {
      enable = true;
      extraConfig =
        # Unfortunately this is handwork for now
        ''
          -- Listen addresses
          setLocal('0.0.0.0:53')
          addLocal('[::]:53')

          -- Who is allowed to query DNS on this forwarder?

          -- Clearnet IPv4 and IPv6
          setACL({"10.0.116.0/24", "10.0.111.0/24", "2a07:54c1:4932::/48"})

          -- Localhost
          addACL("127.0.0.0/8")
          addACL("::1/128")

          -- Tailscale
          addACL("100.64.0.0/10")
          addACL("fd7a:115c:a1e0::/48")

          -- My DN42 address space
          addACL("172.23.99.224/27")
          addACL("fda7:54c1:4932::/48")

          -- Upstream DNS servers:

          -- Zeus for 16.dapperepoging.nl
          newServer({address="${(builtins.elemAt inputs.self.nixosConfigurations.zeus.config.networking.interfaces.ens192.ipv4.addresses 0).address}:5353", pool="zeus"})
          newServer({address="[${(builtins.elemAt inputs.self.nixosConfigurations.zeus.config.networking.interfaces.ens192.ipv6.addresses 0).address}]:5353", pool="zeus"})

          -- Poseidon for nlgld.dn42
          newServer({address="${(builtins.elemAt inputs.self.nixosConfigurations.poseidon.config.networking.interfaces.ens192.ipv4.addresses 0).address}:53", pool="poseidon", checkName="nlgld.dn42", checkType="SOA", mustResolve=true})
          newServer({address="${(builtins.elemAt inputs.self.nixosConfigurations.poseidon.config.networking.interfaces.ens192.ipv6.addresses 0).address}", pool="poseidon", checkName="nlgld.dn42", checkType="SOA", mustResolve=true})

          -- a{0,3}.recursive-servers.dn42 for *.dn42
          newServer({address="172.20.0.53", pool="DN42", checkName="burble.dn42", checkType="SOA", mustResolve=true})
          newServer({address="172.23.0.53", pool="DN42", checkName="burble.dn42", checkType="SOA", mustResolve=true})
          newServer({address="fd42:d42:d42:53::1", pool="DN42", checkName="burble.dn42", checkType="SOA", mustResolve=true})
          newServer({address="fd42:d42:d42:54::1", pool="DN42", checkName="burble.dn42", checkType="SOA", mustResolve=true})

          -- Upstream DNS server, for dapperepoging.nl
          newServer({address="10.0.111.2", pool="upstream"})
          -- newServer({address="2a07:54c1:4932:111::2", pool="upstream"}) -- (Server does not (yet) support IPv6)

          -- Fallback for the internet: {1-4}.dns.nothingtohide.nl
          local hosts = {
            {ip = "192.42.116.9",   name = "1.dns.nothingtohide.nl"},
            {ip = "192.42.116.39",  name = "2.dns.nothingtohide.nl"},
            {ip = "192.42.116.89",  name = "3.dns.nothingtohide.nl"},
            {ip = "192.42.116.139", name = "4.dns.nothingtohide.nl"},
            {ip = "[2001:67c:e60:c0c::53:1]", name = "1.dns.nothingtohide.nl"},
            {ip = "[2001:67c:e60:c0c::53:2]", name = "2.dns.nothingtohide.nl"},
            {ip = "[2001:67c:e60:c0c::53:3]", name = "3.dns.nothingtohide.nl"},
            {ip = "[2001:67c:e60:c0c::53:4]", name = "4.dns.nothingtohide.nl"},
          }
          for _, h in ipairs(hosts) do
            -- DNS-over-HTTPS, TCP/443
            newServer({
              address              = h.ip .. ":443",
              name                 = "doh-" .. h.name,
              tls                  = "openssl",
              dohPath              = "/dns-query",
              subjectName          = h.name,
              validateCertificates = true,
              weight               = 1,
              pool                 = "internet",
            })
            -- DNS-over-TLS, TCP/853
            newServer({
              address              = h.ip .. ":853",
              name                 = "dot-" .. h.name,
              tls                  = "openssl",
              subjectName          = h.name,
              validateCertificates = true,
              weight               = 1,
              pool                 = "internet",
            })
          end

          setServFailWhenNoServer(true)

          addAction(QNameSuffixRule({"16.dapperepoging.nl.", "116.0.10.in-addr.arpa.", "6.1.1.0.2.3.9.4.1.c.4.5.7.0.a.2.ip6.arpa."}), PoolAction("zeus"))
          addAction(QNameSuffixRule({"dapperepoging.nl.","blijmoment.nl", "legacyman.nl", "infrastructurematters.nl", "111.0.10.in-addr.arpa.", "1.1.1.0.2.3.9.4.1.c.4.5.7.0.a.2.ip6.arpa."}), PoolAction("upstream"))
          addAction(QNameSuffixRule({"nlgld.dn42.", "2.3.9.4.1.c.4.5.7.a.d.f.ip6.arpa."}), PoolAction("poseidon")) -- No 99.23.172.in-addr.arpa because that uses RFC2317 and clients don't expect that
          addAction(QNameSuffixRule({"dn42.", "20.172.in-addr.arpa.", "21.172.in-addr.arpa.", "22.172.in-addr.arpa.", "23.172.in-addr.arpa.", "d.f.ip6.arpa."}), PoolAction("DN42"))

          -- Catch AS112 zones before they hit the internet
          addAction(QNameSuffixRule({"localhost", "127.in-addr.arpa", "0.in-addr.arpa", "255.in-addr.arpa", "254.169.in-addr.arpa", "2.0.192.in-addr.arpa", "100.51.198.in-addr.arpa", "113.0.203.in-addr.arpa", "10.in-addr.arpa", "16.172.in-addr.arpa", "17.172.in-addr.arpa", "18.172.in-addr.arpa", "19.172.in-addr.arpa", "24.172.in-addr.arpa", "25.172.in-addr.arpa", "26.172.in-addr.arpa", "27.172.in-addr.arpa", "28.172.in-addr.arpa", "29.172.in-addr.arpa", "30.172.in-addr.arpa", "31.172.in-addr.arpa", "168.192.in-addr.arpa", "64.100.in-addr.arpa", "65.100.in-addr.arpa", "66.100.in-addr.arpa", "67.100.in-addr.arpa", "68.100.in-addr.arpa", "69.100.in-addr.arpa", "70.100.in-addr.arpa", "71.100.in-addr.arpa", "72.100.in-addr.arpa", "73.100.in-addr.arpa", "74.100.in-addr.arpa", "75.100.in-addr.arpa", "76.100.in-addr.arpa", "77.100.in-addr.arpa", "78.100.in-addr.arpa", "79.100.in-addr.arpa", "80.100.in-addr.arpa", "81.100.in-addr.arpa", "82.100.in-addr.arpa", "83.100.in-addr.arpa", "84.100.in-addr.arpa", "85.100.in-addr.arpa", "86.100.in-addr.arpa", "87.100.in-addr.arpa", "88.100.in-addr.arpa", "89.100.in-addr.arpa", "90.100.in-addr.arpa", "91.100.in-addr.arpa", "92.100.in-addr.arpa", "93.100.in-addr.arpa", "94.100.in-addr.arpa", "95.100.in-addr.arpa", "96.100.in-addr.arpa", "97.100.in-addr.arpa", "98.100.in-addr.arpa", "99.100.in-addr.arpa", "100.100.in-addr.arpa", "101.100.in-addr.arpa", "102.100.in-addr.arpa", "103.100.in-addr.arpa", "104.100.in-addr.arpa", "105.100.in-addr.arpa", "106.100.in-addr.arpa", "107.100.in-addr.arpa", "108.100.in-addr.arpa", "109.100.in-addr.arpa", "110.100.in-addr.arpa", "111.100.in-addr.arpa", "112.100.in-addr.arpa", "113.100.in-addr.arpa", "114.100.in-addr.arpa", "115.100.in-addr.arpa", "116.100.in-addr.arpa", "117.100.in-addr.arpa", "118.100.in-addr.arpa", "119.100.in-addr.arpa", "120.100.in-addr.arpa", "121.100.in-addr.arpa", "122.100.in-addr.arpa", "123.100.in-addr.arpa", "124.100.in-addr.arpa", "125.100.in-addr.arpa", "126.100.in-addr.arpa", "127.100.in-addr.arpa", "1.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.ip6.arpa", "0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.0.ip6.arpa", "8.e.f.ip6.arpa", "9.e.f.ip6.arpa", "a.e.f.ip6.arpa", "b.e.f.ip6.arpa", "8.b.d.0.1.0.0.2.ip6.arpa"}), PoolAction("zeus"))

          -- Redirect everything to the nothingtohide.nl DNS servers
          addAction(AllRule(), PoolAction("internet"))

          -- Monitoring and management
          local function readCredential(name)
            local f = assert(io.open(os.getenv("CREDENTIALS_DIRECTORY") .. "/" .. name, "r"))
            local v = f:read("*l")
            f:close()
            return v
          end

          webserver("127.0.0.1:8083")
          setWebserverConfig({ apiKey = readCredential("apikey") })

          controlSocket("127.0.0.1:5199")
          setKey(readCredential("setkey"))
        '';
    };
    zabbixAgent.settings.UserParameter = [
      "pdns.dnsdist.metrics,curl -s -f -m 5 -H 'X-API-Key: $(${lib.getExe' pkgs.coreutils "cat"} ${config.sops.secrets.dnsdist-apikey.path})' 'http://127.0.0.1:8083/metrics'"
    ];
  };

  networking.firewall = {
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [ 53 ];
  };
  environment.systemPackages = with pkgs; [ dnstop ];
}
