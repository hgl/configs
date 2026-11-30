{
  config,
  lib,
  ...
}:
{
  sops.secrets.ddnsCloudflareToken = { };

  # Only the timer runs ddclient. A switch that restarts nscd would otherwise
  # also start ddclient while nscd is down, and without nscd its pre-start
  # can't resolve the dynamic user it runs as.
  systemd.services.ddclient.wantedBy = lib.mkForce [ ];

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
