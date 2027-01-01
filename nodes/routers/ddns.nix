{
  config,
  lib,
  ...
}:
{
  sops.secrets.ddnsCloudflareToken = { };

  # Its pre-start resolves the dynamic user it runs as, which needs nscd. If a
  # switch has stopped nscd, skip this run. Wanting nscd instead could start the
  # old one again, which the switch would then leave running.
  # resolvconf restarts nscd, so let it finish first.
  systemd.services.ddclient = {
    after = [
      "nscd.service"
      "resolvconf.service"
    ];
    serviceConfig.ExecCondition = "${lib.getExe' config.systemd.package "systemctl"} is-active --quiet nscd.service";
  };

  services.ddclient = {
    enable = true;
    interval = "1min";
    usev4 = "ifv4, ifv4=${config.networkd.interfaces.wan.name}";
    usev6 = "ifv6, ifv6=${config.networkd.interfaces.wan.name}";
    protocol = "cloudflare";
    domains = [ config.networking.fqdn ];
    zone = config.networking.domain;
    passwordFile = config.sops.secrets.ddnsCloudflareToken.path;
    # The first attempt after a reboot often fails because DNS isn't up yet,
    # and the default 5m backoff after a failure would outlast the interval.
    extraConfig = "min-error-interval=1m";
  };
}
