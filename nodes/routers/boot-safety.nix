# Keep a remote router reachable across deploys that need a reboot.
#
# A newly written boot entry gets a single try (systemd-boot boot counting).
# The trial boot only counts as good once router-reachability passes, which
# makes it reach boot-complete.target and lets systemd-bless-boot mark the
# entry good. If the check fails, the kernel panics, or the machine hangs
# (hardware watchdog), the next boot skips the bad entry and falls back to the
# newest good generation.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # systemd-boot's EFI vendor GUID. LoaderBootCountPath is only set on a boot
  # whose entry still has a counter, i.e. a trial boot.
  trialBootVar = "/sys/firmware/efi/efivars/LoaderBootCountPath-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f";
in
{
  boot.loader.systemd-boot = {
    bootCounting = {
      enable = true;
      tries = 1;
    };
    # Keep the ESP from filling up, so a deploy can always write a new kernel.
    configurationLimit = 10;
  };

  # A kernel panic reboots after 10s instead of freezing the machine.
  boot.kernel.sysctl."kernel.panic" = 10;

  systemd.settings.Manager = {
    RuntimeWatchdogSec = "30s";
    # Don't leave the hardware watchdog armed into the next boot, which may be
    # an older generation that doesn't feed it.
    RebootWatchdogSec = "0";
  };

  # Blessing only means something during a trial boot. Once that boot's entry
  # has been marked good, running it again fails, so a deploy that changes the
  # unit would report it as failed.
  systemd.services.systemd-bless-boot.restartIfChanged = false;

  systemd.services.router-reachability = {
    description = "Confirm the router is reachable before blessing a trial boot";
    requiredBy = [ "boot-complete.target" ];
    before = [ "boot-complete.target" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "sshd.service"
      "tailscaled.service"
    ];
    unitConfig = {
      ConditionPathExists = trialBootVar;
      FailureAction = "reboot";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "15min";
    };
    path = [
      config.systemd.package
      config.services.tailscale.package
      pkgs.dnsutils
      pkgs.jq
    ];
    script = ''
      deadline=$((SECONDS + 600))
      while :; do
        ssh=no wan=no ts=no
        systemctl is-active --quiet sshd.service && ssh=yes
        # Some ISPs' resolvers don't answer pings.
        dig +time=3 +tries=1 @${lib.head config.networking.nameservers} ${config.networking.domain} >/dev/null 2>&1 && wan=yes
        [[ $(tailscale status --json 2>/dev/null | jq -r .BackendState) == Running ]] && ts=yes
        echo "sshd=$ssh wan=$wan tailscale=$ts"
        if [[ $ssh == yes && $wan == yes && $ts == yes ]]; then
          exit 0
        fi
        if ((SECONDS >= deadline)); then
          echo "router not reachable after 10 minutes, failing the trial boot"
          exit 1
        fi
        sleep 10
      done
    '';
  };
}
