{
  lib,
  config,
  my,
  ...
}:
let
  xfrmInterfaces = lib.filterAttrs (
    _: interface: interface.type == "xfrm"
  ) config.networkd.interfaces;
  serverArtifact = my.artifacts."ipsec-server-${my.node.name}";
in
{
  services.strongswan-swanctl = {
    enable = true;
    package = my.pkgs.strongswan;
    swanctl = {
      connections = lib.mapAttrs (_: interface: {
        version = 2;
        if_id_in = toString interface.xfrmId;
        if_id_out = toString interface.xfrmId;
        pools = [
          "${interface.name}v6"
          "${interface.name}"
        ];
        proposals = [
          "aes128gcm16-prfsha256-curve25519"
          "aes128gcm16-prfsha256-ecp256"
        ];
        local.default = {
          auth = "pubkey";
          id = config.networking.fqdn;
        };
        remote.default = {
          auth = "pubkey";
          id = "*.${interface.name}";
        };
        children.default = {
          local_ts = [
            "0.0.0.0/0"
            "::/0"
          ];
          esp_proposals = [
            "aes128gcm16-curve25519"
            "aes128gcm16-ecp256"
          ];
        };
      }) xfrmInterfaces;
      pools = lib.concatMapAttrs (_: interface: {
        "${interface.name}v6" = {
          addrs = "${interface.ipv6 {
            interfaceId = 2;
            prefixLength = 120;
          }}";
          dns = [ (interface.ipv6 { interfaceId = 1; }) ];
        };
        ${interface.name} = {
          addrs = "${interface.poolv4.startIp}-${interface.poolv4.endIp}";
          dns = [ (interface.ipv4 { hostId = 1; }) ];
        };
      }) xfrmInterfaces;
    };
  };

  systemd.services.strongswan-swanctl = {
    # nixpkgs' definition includes a lot of not needed dependencies here
    path = lib.mkForce [ ];
  };

  sops.secrets."ipsec-server.key" = serverArtifact.key.sopsSecret;
  environment.etc = {
    "swanctl/ecdsa/server.key".source = config.sops.secrets."ipsec-server.key".path;
    "swanctl/x509/server.crt".source = serverArtifact.cert.path;
    "swanctl/x509ca/ca.crt".source = my.artifacts.ipsec-ca.cert.path;
  }
  # Only there if a client is disabled.
  // lib.optionalAttrs (my.artifacts ? ipsec-crl) {
    "swanctl/x509crl/clients.crl".source = my.artifacts.ipsec-crl.path;
  };

  networkd.interfaces.wan.nftables.chains.filter.input.filter = ''
    udp dport 500 accept comment "Allow ISAKMP"
    udp dport 4500 accept comment "Allow IPsec NAT-T"
    meta l4proto esp accept comment "Allow ESP"
  '';
}
