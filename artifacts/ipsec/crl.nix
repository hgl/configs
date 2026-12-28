# Revokes the certificates of the disabled VPN clients.
{
  lib,
  mkArtifact,
  cfssl,
  my,
}:
let
  disabled = lib.filterAttrs (_: client: client.disabled or false) (
    import ../../private/vpn/clients.nix
  );
in
lib.optionalAttrs (disabled != { }) {
  crl = mkArtifact {
    name = "ipsec-crl";
    nativeBuildInputs = [
      cfssl
      my.pkgs.cert
    ];
    buildCommand = ''
      for cert in ${
        toString (lib.mapAttrsToList (name: _: my.artifacts."ipsec-client-${name}".cert.path) disabled)
      }; do
        cert json .serial_number "$cert"
      done >serials
      {
        echo '-----BEGIN X509 CRL-----'
        cfssl gencrl serials \
          ${my.artifacts.ipsec-ca.cert.path} \
          ${my.artifacts.ipsec-ca.key.path} \
          $((10 * 365 * 24 * 3600)) |
          fold -w 64
        echo '-----END X509 CRL-----'
      } >$out
    '';
  };
}
