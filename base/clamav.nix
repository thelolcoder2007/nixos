{
  services.clamav = {
    daemon.enable = true;
    updater = {
      enable = true;
      interval = "hourly";
    };

    scanner = {
      enable = true;
      interval = "*-*-* 04:00:00"; # Every day at 04:00 AM
    };
  };
}
