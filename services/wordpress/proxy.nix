# The site's public face: its domains, TLS, and the redirect to the main
# domain, in the nginx virtual host app.nix serves the site from.
{
  lib,
  my,
  service,
  ...
}:
let
  cfg = service.config;
  mainDomain = lib.head cfg.domains;
  # The names of the hosts playing each of the service's roles.
  playing = role: lib.attrNames my.nodes.services.${service.name}.roles.${role}.hosts;
in
{
  assertions = [
    {
      assertion = playing "app" == [ my.nodes.current.name ];
      message = "Service ${service.name}: the app role must run on the proxy's node, ${my.nodes.current.name}, and on no other node.";
    }
  ];

  services.nginx = {
    enable = true;
    virtualHosts."wordpress-${service.config.name}" = {
      serverName = mainDomain;
      serverAliases = lib.drop 1 cfg.domains;
      forceSSL = true;
      enableACME = true;
      extraConfig = ''
        add_header Strict-Transport-Security "max-age=63072000" always;
        add_header Alt-Svc 'h3=":$server_port"; ma=2592000';
        if ($server_name != ${mainDomain}) {
          return 301 https://${mainDomain}$request_uri;
        }
      '';
    };
  };
}
