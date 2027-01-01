{
  lib,
  config,
  my,
  pkgs,
  ...
}:
let
  xfrmInterfaces = lib.filterAttrs (
    _: interface: interface.type == "xfrm"
  ) config.networkd.interfaces;
  interfaces = lib.mapAttrsToList (_: i: i.name) xfrmInterfaces;
  files = map (name: "/run/ipsec-pools/${name}.conf") interfaces;
  swanctl = "${config.services.strongswan-swanctl.package}/sbin/swanctl";
  serverArtifact = my.artifacts."ipsec-server-${my.node.name}";
in
{
  imports = [ my.inputs'.networkd-watcher.modules.networkd-watcher ];

  # swanctl reads these on boot before the watcher runs. Keep them in place
  # across service restarts and ignore files left behind by removed links.
  systemd.tmpfiles.rules = map (file: "f ${file} 0644 root root -") files;

  services.strongswan-swanctl = {
    enable = true;
    package = my.pkgs.strongswan;
    includes = files;
    swanctl.connections = lib.mapAttrs (_: interface: {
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
    # IPv4 and private IPv6 pools are available even before the WAN comes up.
    swanctl.pools = lib.concatMapAttrs (_: interface: {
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

  systemd.services.strongswan-swanctl = {
    # The nixpkgs module adds command-line tools that this service does not use.
    path = lib.mkForce [ ];
  };

  # Each XFRM link gets its own delegated /64. The hook overrides its
  # private IPv6 pool only while the link has a preferred global address.
  systemd.services.networkd-watcher.after = [ "strongswan-swanctl.service" ];

  services.networkd-watcher = {
    enable = true;
    rules.ipsec-pools = {
      inherit interfaces;
      properties = [ "DYNAMIC_IPV6_ADDRS" ];
      script = pkgs.writeShellScript "ipsec-pools" ''
        set -euo pipefail
        case "$IFACE" in
          ${lib.concatMapAttrsStringSep "\n" (
            name: i: "${lib.escapeShellArg i.name}) connection=${lib.escapeShellArg name} ;;"
          ) xfrmInterfaces}
          *)
            echo "unknown interface: $IFACE" >&2
            exit 1
            ;;
        esac

        file="/run/ipsec-pools/$IFACE.conf"
        # Addresses are ordered by preferred lifetime. Networkd sets the
        # gateway to ::1. A new pool name keeps existing leases intact.
        for cidr in $DYNAMIC_IPV6_ADDRS; do
          [[ $cidr == [23]???*::1/64 ]] || continue
          gateway=''${cidr%/64}
          prefix=''${gateway%::1}
          pool="''${IFACE}v6-''${prefix//:/-}"
          cat <<EOF
        pools {
          $pool {
            addrs = ''${gateway%1}2/120
            dns = $gateway
          }
        }
        connections {
          $connection {
            pools = $pool, $IFACE
          }
        }
        EOF
          break
        done > "$file.new"
        if [[ -n $DYNAMIC_IPV6_ADDRS && ! -s $file.new ]]; then
          echo "$IFACE: no usable IPv6 address in: $DYNAMIC_IPV6_ADDRS" >&2
        fi

        # swanctl reads the file during startup. A matching file is enough
        # unless the previous reload failed or was interrupted.
        if [[ ! -e "$file.pending" ]] && ${pkgs.diffutils}/bin/cmp -s "$file.new" "$file"; then
          rm -f "$file.new"
          exit 0
        fi
        touch "$file.pending"
        mv "$file.new" "$file"
        ${swanctl} --load-pools
        ${swanctl} --load-conns
        rm -f "$file.pending"
      '';
    };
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
