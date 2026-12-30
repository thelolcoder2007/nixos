{
  lib,
  pkgs,
  ...
}:
let
  port = 11753;
  stateDir = "/var/lib/openrct2";
  parkFile = "${stateDir}/park.park";

  # Scenario used to seed park.park on first start (relative to game_path)
  seedScenario = "${stateDir}/rct2/Scenarios/Build your own Six Flags Holland.SC6";

  configFile = pkgs.writeText "openrct2-config.ini" ''
    [general]
    game_path = "${stateDir}/rct2"
    autosave = 1
    autosave_amount = 10
    confirmation_prompt = false
    play_intro = false
    show_fps = false
    sound = false
    master_sound = false

    [network]
    player_name = "Server"
    default_port = ${toString port}
    default_password = ""
    maxplayers = 16
    server_name = "My OpenRCT2 server"
    server_description = "Hosted on NixOS"
    server_greeting = "Welcome!"
    advertise = false
    stay_connected = true
    known_keys_only = false
    pause_server_if_no_clients = true
    log_chat = true
    log_server_actions = true
    desync_debugging = false
  '';

  prepare = pkgs.writeShellScript "openrct2-prepare" ''
    set -eu
    ${lib.getExe' pkgs.coreutils "install"} -m644 ${configFile} ${stateDir}/config.ini

    if [ ! -e ${parkFile} ]; then
      if [ ! -r "${seedScenario}" ]; then
        echo "park.park missing and seed scenario not found: ${seedScenario}" >&2
        exit 1
      fi
      echo "Generating ${parkFile} from ${seedScenario}"
      cp "${seedScenario}" ${parkFile}
    fi
  '';
in
{
  systemd.services.openrct2-ds = {
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStartPre = prepare;
      ExecStart = "${pkgs.openrct2}/bin/openrct2-cli host ${parkFile} --port ${toString port} --headless --user-data-path ${stateDir}";
      WorkingDirectory = stateDir;
      Restart = "on-failure";
      RestartSec = 5;

      DynamicUser = true;
      StateDirectory = lib.last (lib.split "/" stateDir);
      # Allow world-readable logs
      StateDirectoryMode = "0755";
      UMask = "0033";

      # Hardening
      NoNewPrivileges = true;
      CapabilityBoundingSet = "";
      AmbientCapabilities = "";
      PrivateTmp = true;
      PrivateDevices = true;
      PrivateUsers = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectProc = "invisible";
      ProcSubset = "pid";
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      RemoveIPC = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [
        "@system-service"
        "~@privileged"
        "~@resources"
      ];
    };
  };

  networking.firewall.allowedTCPPorts = [ port ];
  x.alloy.logfile = {
    "openrct2_chats".path = "/var/lib/private/openrct2/chatLogs/*.txt";
    "openrct2_server".path = "/var/lib/private/openrct2/serverLogs/*/*.txt";
  };
}
