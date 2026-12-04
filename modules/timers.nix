{
  pkgs,
  username,
  ...
}:

let
  scriptsDir = "/home/${username}/drive/raspberry_pi_4/scripts";

  # Helper to run user maintenance scripts restored via Duplicati.
  # Uses ConditionPathExists so timers stay idle until the backup is restored.
  mkScriptJob =
    {
      name,
      script,
      onCalendar,
    }:
    {
      service = {
        description = "Run ${script} maintenance script";
        unitConfig.ConditionPathExists = "${scriptsDir}/${script}";
        path = with pkgs; [
          bash
          coreutils
          curl
          docker
          findutils
          gawk
          gnugrep
          gnused
          iputils
        ];
        serviceConfig = {
          Type = "oneshot";
          User = username;
          ExecStart = "${pkgs.bash}/bin/bash ${scriptsDir}/${script}";
        };
      };
      timer = {
        description = "Schedule for ${script}";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = onCalendar;
          Persistent = false;
        };
      };
    };

  piholeCheck = mkScriptJob {
    name = "pihole-check";
    script = "pihole.sh";
    onCalendar = "minutely";
  };

  duckdnsUpdate = mkScriptJob {
    name = "duckdns-update";
    script = "duck.sh";
    onCalendar = "*:0/5";
  };

  autoremoveTorrents = mkScriptJob {
    name = "autoremove-torrents";
    script = "autoremove-torrents.sh";
    onCalendar = "*:0/10";
  };
in
{
  # Ensure log directory for duck.sh exists
  systemd.tmpfiles.rules = [
    "d /home/${username}/duckdns 0755 ${username} users -"
  ];

  systemd.services = {
    pihole-check = piholeCheck.service;
    duckdns-update = duckdnsUpdate.service;
    autoremove-torrents = autoremoveTorrents.service;

    nightly-poweroff = {
      description = "Nightly server poweroff";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.systemd}/bin/systemctl poweroff";
      };
    };
  };

  systemd.timers = {
    pihole-check = piholeCheck.timer;
    duckdns-update = duckdnsUpdate.timer;
    autoremove-torrents = autoremoveTorrents.timer;

    nightly-poweroff = {
      description = "Power off server daily at 01:00";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "*-*-* 01:00:00";
        Persistent = false;
      };
    };
  };
}
