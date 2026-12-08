{
  lib,
  config,
  my,
  ...
}:
{
  sops.secrets.tailscale-authkey = {
    # Copied into the store on its own, not as a path inside the repository.
    sopsFile = builtins.path {
      path = "${my.nodes.current.privatePath}/vpn/tailscale/authkey";
      name = "tailscale-authkey";
    };
    format = "binary";
  };
  services.tailscale = {
    enable = true;
    interfaceName = "tailscale";
    authKeyFile = config.sops.secrets.tailscale-authkey.path;
    extraSetFlags = [
      "--advertise-exit-node"
      "--accept-routes"
      "--snat-subnet-routes=false"
      "--ssh"
      "--accept-dns=false"
      "--advertise-routes=${
        lib.concatStringsSep "," (
          lib.concatMap
            (interfaceName: [
              (config.networkd.interfaces.${interfaceName}.ipv6 {
                interfaceId = 0;
                prefixLength = 64;
              })
              (config.networkd.interfaces.${interfaceName}.ipv4 {
                hostId = 0;
                prefixLength = 24;
              })
            ])
            [
              config.networkd.interfaces.lan.name
              config.networkd.interfaces.guest-lan.name
              config.networkd.interfaces.ipsec.name
              config.networkd.interfaces.guest-ipsec.name
            ]
        )
      }"
    ];
  };

  services.dnsmasq.settings = {
    # insecure, but is required for local resolver to work
    # for site-to-site tailscale
    stop-dns-rebind = false;
    # TODO: find out why using IPv6 here resulting in hanging DNS queries
    server =
      lib.mapAttrsToList (_: router: "//${router.config.networkd.interfaces.lan.ipv4 { hostId = 1; }}") (
        lib.removeAttrs my.nodes.groups.routers.hosts [ my.nodes.current.name ]
      )
      ++ [ "/ts.net/100.100.100.100" ];
  };

  networkd.interfaces.wan.nftables.chains.filter.input.filter = ''
    udp dport ${toString config.services.tailscale.port} accept comment "Allow tailscale"
  '';

  # For site-to-site tunnel
  # https://tailscale.com/kb/1214/site-to-site#clamp-the-mss-to-the-mtu
  networking.nftables.tables."interface-${config.services.tailscale.interfaceName}" = {
    family = "inet";
    content = ''
      chain forward {
        type filter hook forward priority mangle;
        oifname "${config.services.tailscale.interfaceName}" tcp flags syn tcp option maxseg size set rt mtu
      }
    '';
  };
}
