<!-- markdownlint-disable MD013 -->

# nixos

## Setup

1. Boot into system like normal
2. `git clone https://github.com/thelolcoder2007/nixos <somewhere>`
3. Run `<somewhere>/setup/setup.sh`
4. Put GUIDs of disks into `flake.nix`
5. `sudo nixos-install --flake ".#<hostname>"`
6. Reboot

## TODO

- [ ] Rotate all secrets in preperation of full AGE-PQ
- [ ] Think about all `prodHost`-enabled nginx virtualHosts (since the reverse-proxy host is not within this flake)
- [ ] Good look to all Matrix options
  - [ ] Continuwuity
  - [ ] Element-call and Livekit setup
  - [ ] Matrix clients
- [ ] Logging: Make users for every service so all logs are not world-readable but only readable by Alloy
- [ ] Set up SSH CA
- [ ] Set up pxeboot (branch pxe-build)
- [ ] Set up impermanence

## DONE

- [x] Make nginx work modularly without weird `(import ./bullshit.nix)` shennanigans
- [x] Implement database/postgres.nix
- [x] Implement networking/server/HTTP/defaults.nix
- [x] Implement Poseidon
- [x] Find a better place for networking/server/BGP/DN42-cert.nix
- [x] Make sure the cert gets checked every couple days
- [x] Add ACME server
- [x] Make sure nixos hosts can receive certs from ACME server (`x.nginx.virtualHosts.<name>.localAcmeHost`)
- [x] Add centralized logging facility to Hera
- [x] Make nginx logging less ugly (see networking/server/HTTP/defaults.nix:60)
- [x] My own ROA as part of Poseidon's closure
- [x] Dynamically add DN42 advertisement to Tailscale
- [x] Make reverse-DNS automatically set its records based on the respective forward DNS
  - [x] IPv4
  - [x] IPv6
- [x] Add `nix-collect-garbage -d --except <the last derivation of these hosts>` makefile target
- [x] Make up a name for games server
- [x] Add games
  - [x] Factorio
  - [x] Mindustry
  - [x] Minecraft
  - [x] OpenRCT2
  - [x] OpenTTD
  - [x] Satisfactory
  - [x] Rust
- [x] Decrease the amount of secrets Xenoi can read (it is a worrying amount)
- [x] Make makefile more parametrized (things like foreach host, targets for every host, etc)
- [x] Make all logs point to Hera instead of local files
  - [x] Hera
  - [x] Hermes
  - [x] Pankration
  - [x] Poseidon
  - [x] Zeus
- [x] Make Alloy logging module
