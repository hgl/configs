{ config, lib, ... }:
{
  time.timeZone = "Europe/London";
  services.btrfs.autoScrub.enable = true;

  # The Host header alone must never grant WAN clients access to AdGuard.
  # Use the private LAN address even when the LAN has a delegated prefix.
  services.dnsmasq.settings.host-record = [
    "adguard,adguard.${config.networking.hostName}.internal,${
      config.networkd.interfaces.lan.ipv4 { hostId = 1; }
    }"
  ];
  services.nginx.virtualHosts.ad.extraConfig = ''
    allow ${config.networkd.ipv4Prefix};
    allow ${config.networkd.ulaPrefix};
    deny all;
  '';

  # Makes forwarding Tailscale's traffic faster, for an exit node and subnet router.
  # https://tailscale.com/kb/1320/performance-best-practices
  systemd.network.links."10-${config.networkd.interfaces.wan.name}".linkConfig = {
    GenericReceiveOffloadUDPForwarding = true;
    GenericReceiveOffloadList = false;
  };

  # Hyperoptic uses CGNAT. Publish only a global address from the delegated
  # LAN prefix, even if the WAN itself has only a link-local IPv6 address.
  services.ddclient = {
    usev4 = lib.mkForce "disabled";
    usev6 = lib.mkForce "ifv6, ifv6=${config.networkd.interfaces.lan.name}";
  };
}
