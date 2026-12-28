# Each router's certificate. A new one is made when the router's domain changes
# or the certificate is about to expire. Clients only need the CA's, so they
# aren't affected.
{
  lib,
  mkArtifact,
  openssl,
  my,
}:
lib.mapAttrs (
  name: router:
  let
    domain = router.config.networking.fqdn;
  in
  mkArtifact {
    name = "ipsec-server-${name}";
    outputs = {
      cert = "public";
      key = "secret";
    };
    nativeBuildInputs = [ openssl ];
    buildCommand = ''
      openssl ecparam -genkey -name prime256v1 -noout -out $key
      openssl req \
        -key $key \
        -CAkey ${my.artifacts.ipsec-ca.key.path} \
        -CA ${my.artifacts.ipsec-ca.cert.path} \
        -config "" \
        -subj '/CN=${domain}' \
        -addext 'subjectAltName=DNS:${domain}' \
        -addext 'extendedKeyUsage=serverAuth' \
        -days 3650 \
        -batch \
        -out $cert
    '';
    checkPhase = ''
      [[ $(openssl x509 -noout -subject -nameopt RFC2253 -in $cert) = 'subject=CN=${domain}' ]]
      openssl x509 -noout -checkend $((30 * 24 * 3600)) -in $cert
    '';
  }
) my.nodes.routers.hosts
