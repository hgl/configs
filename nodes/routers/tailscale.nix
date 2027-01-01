{
  lib,
  config,
  my,
  ...
}:
let
  inherit (config.networking) hostName;
  inherit (config.networkd.interfaces) lan;
  otherRouters = lib.removeAttrs my.nodes.routers.hosts [ my.node.name ];
  # Each router answers for its own domain, like nas.rcn.internal. The domain
  # says which router knows a name, so questions are never forwarded in a loop.
  siteDomain = hostName: "${hostName}.internal";
  # What devices try after a name without a dot, their own site first.
  searchDomains = lib.concatMapStringsSep "," siteDomain ([ hostName ] ++ lib.attrNames otherRouters);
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
    # Only for the LAN, so guests aren't listed.
    domain = "${siteDomain hostName},${
      lan.ipv4 {
        hostId = 0;
        prefixLength = 24;
      }
    }";
    dhcp-option = [
      "tag:${lan.name},option:domain-search,${searchDomains}"
      "tag:${lan.name},option6:domain-search,${searchDomains}"
    ];
    # Devices try the search domains first, so without these the router's own
    # names would have to wait for the other sites to answer.
    interface-name = map (name: "${name}.${siteDomain hostName},${lan.name}") (
      [ hostName ] ++ config.networkd.hostNameAliases
    );
    # insecure, but is required for local resolver to work
    # for site-to-site tailscale
    stop-dns-rebind = false;
    # TODO: find out why using IPv6 here resulting in hanging DNS queries
    server =
      lib.mapAttrsToList (
        name: router: "/${siteDomain name}/${router.config.networkd.interfaces.lan.ipv4 { hostId = 1; }}"
      ) otherRouters
      ++ [
        # Answer for this router's own domain, and never forward it.
        "/internal/"
        # Never forward names without a dot either.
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
