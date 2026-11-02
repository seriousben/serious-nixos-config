{
  config,
  pkgs,
  ...
}:
let
  home = config.home.homeDirectory;
  scriptsDir = "${home}/src/seriousben/serious-nixos-config/scripts";

  # Files launchd writes maintenance output to. All maintenance scripts log to
  # stderr, so the stdout files stay empty.
  maintenanceLogs = [
    "${home}/gc_screenshot-stderr.log"
    "${home}/gc_screenshot-stdout.log"
    "${home}/organize_downloads-stderr.log"
    "${home}/organize_downloads-stdout.log"
    "${home}/cleanup_agent_plans-stderr.log"
    "${home}/cleanup_agent_plans-stdout.log"
    "${home}/rotate_logs-stderr.log"
    "${home}/rotate_logs-stdout.log"
  ];

  # Named wrapper scripts for launchd agents
  gc-screenshots = pkgs.writeShellScript "gc-screenshots" ''
    exec ${scriptsDir}/cleanup-screenshots.sh --verbose
  '';
  organize-downloads = pkgs.writeShellScript "organize-downloads" ''
    exec ${scriptsDir}/organize-downloads.sh --verbose
  '';
  cleanup-agent-plans = pkgs.writeShellScript "cleanup-agent-plans" ''
    exec ${scriptsDir}/cleanup-agent-plans.sh --verbose
  '';
  rotate-logs = pkgs.writeShellScript "rotate-logs" ''
    exec ${scriptsDir}/rotate-logs.sh --verbose ${builtins.concatStringsSep " " maintenanceLogs}
  '';
in
{
  imports = [ ./user ];

  # Skip the home-configuration.nix manpage: its options.json generator
  # references the nixpkgs source without string context, which emits a build
  # warning. Options are available via nixd and the online reference instead.
  manual.manpages.enable = false;

  # macOS-specific: launchd agents
  launchd = {
    enable = true;
    agents = {
      gc_screenshots = {
        enable = true;
        config = {
          Program = "${gc-screenshots}";
          ProgramArguments = [ "${gc-screenshots}" ];
          RunAtLoad = false;
          KeepAlive = false;
          # Calendar-anchored, not startInterval: missed runs (sleep/reboot) fire
          # on next wake instead of silently never firing.
          StartCalendarInterval = {
            Hour = 12;
            Minute = 0;
          };
          StandardErrorPath = "${config.home.homeDirectory}/gc_screenshot-stderr.log";
          StandardOutPath = "${config.home.homeDirectory}/gc_screenshot-stdout.log";
        };
      };
      organize_downloads = {
        enable = true;
        config = {
          Program = "${organize-downloads}";
          ProgramArguments = [ "${organize-downloads}" ];
          RunAtLoad = false;
          KeepAlive = false;
          StartCalendarInterval = {
            Hour = 12;
            Minute = 0;
          };
          StandardErrorPath = "${config.home.homeDirectory}/organize_downloads-stderr.log";
          StandardOutPath = "${config.home.homeDirectory}/organize_downloads-stdout.log";
        };
      };
      cleanup_agent_plans = {
        enable = true;
        config = {
          Program = "${cleanup-agent-plans}";
          ProgramArguments = [ "${cleanup-agent-plans}" ];
          RunAtLoad = false;
          KeepAlive = false;
          StartCalendarInterval = {
            Hour = 12;
            Minute = 0;
          };
          StandardErrorPath = "${config.home.homeDirectory}/cleanup_agent_plans-stderr.log";
          StandardOutPath = "${config.home.homeDirectory}/cleanup_agent_plans-stdout.log";
        };
      };
      # Runs after the other maintenance agents (hour 12) so it rotates the
      # output they just wrote. Truncates in place; see scripts/rotate-logs.sh.
      rotate_logs = {
        enable = true;
        config = {
          Program = "${rotate-logs}";
          ProgramArguments = [ "${rotate-logs}" ];
          RunAtLoad = false;
          KeepAlive = false;
          StartCalendarInterval = {
            Hour = 13;
            Minute = 0;
          };
          StandardErrorPath = "${config.home.homeDirectory}/rotate_logs-stderr.log";
          StandardOutPath = "${config.home.homeDirectory}/rotate_logs-stdout.log";
        };
      };
    };
  };
}
