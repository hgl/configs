# The key routers join the tailnet with. Tailscale's expire, so a new one is
# made when it has.
{
  mkArtifact,
  sops,
  my,
}:
mkArtifact {
  name = "tailscale-authkey";
  outputs = {
    key = "secret";
    expiry = "public";
  };
  nativeBuildInputs = [
    sops
    my.pkgs.tailscale-utils
  ];
  buildCommand = ''
    secrets=${../private/secrets.yaml}
    TS_API_CLIENT_ID=$(sops decrypt --extract '["tailscale"]["oauthId"]' $secrets)
    TS_API_CLIENT_SECRET=$(sops decrypt --extract '["tailscale"]["oauthSecret"]' $secrets)
    export TS_API_CLIENT_ID TS_API_CLIENT_SECRET
    tailscale-authkey -reusable -preauth -tags tag:router $key
    mv $key.expiry $expiry
  '';
  checkPhase = ''
    (($(<$expiry) > $(date +%s)))
  '';
}
