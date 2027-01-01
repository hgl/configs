{
  lib,
  config,
  my,
  ...
}:
let
  # The names without a dot that a router's dnsmasq can answer by itself.
  localNames =
    config:
    let
      inherit (config.services.dnsmasq) settings;
    in
    lib.filter (name: !lib.hasInfix "." name) (
      lib.unique (
        map (record: lib.head (lib.splitString "," record)) (
          settings.interface-name ++ settings.dhcp-host ++ settings.host-record or [ ]
        )
      )
    );
in
{
  sops.secrets.tailscale-authkey = my.artifacts.tailscale-authkey.key.sopsSecret;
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
    # Queries from the other routers arrive here. With bind-dynamic, dnsmasq
    # ignores them unless the interface is listed.
    interface = [ config.services.tailscale.interfaceName ];
    no-dhcp-interface = [ config.services.tailscale.interfaceName ];
    # insecure, but is required for local resolver to work
    # for site-to-site tailscale
    stop-dns-rebind = false;
    # TODO: find out why using IPv6 here resulting in hanging DNS queries
    server =
      lib.mapAttrsToList (
        _: router:
        "/${lib.concatStringsSep "/" (lib.subtractLists (localNames config) (localNames router.config))}/${
          router.config.networkd.interfaces.lan.ipv4 { hostId = 1; }
        }"
      ) (lib.removeAttrs my.nodes.routers.hosts [ my.node.name ])
      ++ [
        # Never forward other names without a dot. Routers that forward them
        # to each other do so in an endless loop.
        "//"
        "/ts.net/100.100.100.100"
      ];
  };

  networkd.interfaces.wan.nftables.chains = {
    filter.input.filter = ''
      udp dport ${toString config.services.tailscale.port} accept comment "Allow tailscale"
    '';
    # With snat-subnet-routes off, Tailscale doesn't do this for the devices
    # that use the router as an exit node. All IPv4 is already masqueraded.
    nat.postrouting.srcnat = ''
      iifname "${config.services.tailscale.interfaceName}" meta nfproto ipv6 masquerade
    '';
  };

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
