# Each VPN client's certificate, and the uuid that lets a new profile replace the
# one it has installed.
{
  lib,
  mkArtifact,
  openssl,
  util-linux,
  my,
}:
lib.mapAttrs (
  name: client:
  let
    # The routers tell the two kinds of clients apart by it.
    domain = "${name}.${if client.group == "guests" then "guest-ipsec" else "ipsec"}";
  in
  mkArtifact {
    name = "ipsec-client-${name}";
    # Not public, since they tell who the clients are.
    outputs = {
      cert = "private";
      key = "secret";
      uuid = "private";
    };
    nativeBuildInputs = [
      openssl
      util-linux # for uuidgen
    ];
    buildCommand = ''
      openssl ecparam -genkey -name prime256v1 -noout -out $key
      openssl req \
        -key $key \
        -CAkey ${my.artifacts.ipsec-ca.key.path} \
        -CA ${my.artifacts.ipsec-ca.cert.path} \
        -config "" \
        -subj '/CN=${domain}' \
        -addext 'subjectAltName=DNS:${domain}' \
        -addext 'extendedKeyUsage=clientAuth' \
        -days 3650 \
        -batch \
        -out $cert
      uuidgen >$uuid
    '';
  }
) (import ../../private/vpn/clients.nix)
