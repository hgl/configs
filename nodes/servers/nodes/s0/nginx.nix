{ config, ... }:
{
  # Looks up the hosts main proxies while nginx runs.
  services.nginx.resolver.addresses = [ "127.0.0.53" ];
  services.nginx.virtualHosts.main = {
    serverName = config.networking.domain;
    root = "/srv/www/main";
    forceSSL = true;
    enableACME = true;
    extraConfig = ''
      add_header Strict-Transport-Security "max-age=63072000" always;
      add_header Alt-Svc 'h3=":$server_port"; ma=2592000';
    '';
  };
}
