# Signs the certificates of the routers and the VPN clients. Replacing it means
# giving every client a new profile.
{ mkArtifact, openssl }:
mkArtifact {
  name = "ipsec-ca";
  outputs = {
    cert = "public";
    key = "secret";
  };
  nativeBuildInputs = [ openssl ];
  buildCommand = ''
    openssl ecparam -genkey -name prime256v1 -noout -out $key
    openssl req -x509 \
      -key $key \
      -subj '/CN=HGL IPsec CA' \
      -config "" \
      -addext 'basicConstraints=critical,CA:TRUE' \
      -addext 'keyUsage=critical,keyCertSign,cRLSign' \
      -days 3650 \
      -out $cert
  '';
}
