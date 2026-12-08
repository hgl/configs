# The site itself: nginx serving its files, php-fpm running it, and redis as
# its object cache.
{
  config,
  lib,
  pkgs,
  my,
  service,
  ...
}:
let
  cfg = service.config;
  name = "wordpress-${service.config.name}";
  group = config.users.users.${cfg.user}.group;
  # The names of the hosts playing each of the service's roles.
  playing = role: lib.attrNames my.nodes.services.${service.name}.roles.${role}.hosts;
in
{
  assertions = [
    {
      assertion = lib.elem my.nodes.current.name (playing "proxy");
      message = "Service ${service.name}: the proxy role must run on the app's node, ${my.nodes.current.name}.";
    }
    {
      assertion = playing "db" == [ my.nodes.current.name ];
      message = "Service ${service.name}: the db role must run on the app's node, ${my.nodes.current.name}, and on no other node.";
    }
  ];

  users.users.${cfg.user} = {
    group = config.services.nginx.group;
    extraGroups = [ "systemd-journal" ];
    isSystemUser = true;
  };
  systemd.tmpfiles.rules = [ "d ${cfg.dir} - ${cfg.user} ${group}" ];

  services.phpfpm.pools.${name} = {
    inherit (cfg) user;
    group = config.services.nginx.group;
    phpPackage = pkgs.php84.withExtensions (
      { enabled, all }:
      enabled
      ++ (with all; [
        imagick
        apcu
      ])
    );
    settings = {
      "listen.owner" = config.services.nginx.user;
      "listen.group" = config.services.nginx.group;
      "pm" = "dynamic";
      "pm.max_children" = 32;
      "pm.start_servers" = 2;
      "pm.min_spare_servers" = 2;
      "pm.max_spare_servers" = 4;
      "pm.max_requests" = 500;
      "catch_workers_output" = true;
    };
  };

  services.redis.servers.${name} = {
    enable = true;
    inherit (cfg) user;
    inherit group;
  };

  services.nginx = {
    enable = true;
    virtualHosts.${name} = {
      root = cfg.dir;
      locations = {
        "= /favicon.ico" = {
          extraConfig = ''
            log_not_found off;
            access_log off;
          '';
        };
        "= robots.txt" = {
          extraConfig = ''
            log_not_found off;
            access_log off;
          '';
        };
        "/" = {
          index = "index.php";
          tryFiles = "$uri $uri/ /index.php?$args";
        };
        # Deny access to any files with a .php extension in the uploads directory
        # Works in sub-directory installs and also in multisite network
        # Keep logging the requests to parse later (or to pass to firewall utilities such as fail2ban)
        "~* /(?:uploads|files)/.*\\.php$" = {
          extraConfig = ''
            deny all;
          '';
        };
        "~ \\.php$" = {
          extraConfig = ''
            fastcgi_intercept_errors on;
            fastcgi_pass unix:${config.services.phpfpm.pools.${name}.socket};
          '';
        };
        "~* \\.(js|css|png|jpg|jpeg|gif|ico)$" = {
          extraConfig = ''
            valid_referers ${toString cfg.domains};
            if ($invalid_referer) {
              return 403;
            }

            add_header Vary Accept;
          '';
        };
      };
    };
  };
}
