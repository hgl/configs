# The profile each VPN client installs, at
# build/artifacts/results/mobileprofile-<name>/mobileconfig. It has the client's
# private key in it, so it's never committed.
{
  lib,
  mkArtifact,
  my,
}:
let
  clients = lib.filterAttrs (_: client: !(client.disabled or false)) (
    import ../../private/vpn/clients.nix
  );
  servers = lib.mapAttrsToList (_: router: router.config.networking.fqdn) my.nodes.routers.hosts;
in
lib.mapAttrs (
  name: client:
  let
    isAdmin = client.group == "admins";
    artifact = my.artifacts."ipsec-client-${name}";
  in
  mkArtifact {
    name = "mobileprofile-${name}";
    outputs.mobileconfig = "local";
    nativeBuildInputs = [ my.pkgs.mobileconfig ];
    # Admins can connect to every router.
    buildCommand = ''
      mobileconfig \
        ${artifact.uuid.path} \
        ${artifact.key.path} \
        ${artifact.cert.path} \
        ${my.artifacts.ipsec-ca.cert.path} \
        ${lib.escapeShellArg (if isAdmin then "VPN" else client.vpnName)} \
        ${toString (if isAdmin then servers else lib.take 1 servers)} \
        >$mobileconfig
    '';
  }
) clients
