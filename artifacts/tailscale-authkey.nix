# The key routers join the tailnet with. Tailscale's expire, so a new one is
# made when it has.
{
  mkArtifact,
  sops,
  yq,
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
    yq
    my.pkgs.tailscale-utils
  ];
  buildCommand = ''
    IFS=, read -r TS_API_CLIENT_ID TS_API_CLIENT_SECRET < <(
      sops decrypt ${../private/vpn/tailscale.yaml} |
        yq --raw-output '"\(.oauth_id),\(.oauth_secret)"'
    )
    export TS_API_CLIENT_ID TS_API_CLIENT_SECRET
    tailscale-authkey -reusable -preauth -tags tag:router $key
    mv $key.expiry $expiry
  '';
  checkPhase = ''
    (($(<$expiry) > $(date +%s)))
  '';
}
