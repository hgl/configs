# WordPress, in these roles:
#
#   proxy          the site's public domains: TLS, and the redirect to the
#                  main domain
#   app            nginx serving the site's files, php-fpm and redis
#   db             the site's MariaDB database
#   backup-target  where the site is backed up to
#
# For now, proxy, app and db must run on the same node: running them apart
# needs a private network between the nodes, which isn't decided yet.
#
# What the roles create is named after the service's name, wordpress-<name>,
# so that several sites can share a node.
{
  config,
  lib,
  ...
}:
let
  inherit (lib) types;
in
{
  options = {
    domains = lib.mkOption {
      type = types.nonEmptyListOf types.nonEmptyStr;
      description = "The site's domains. The first is the main one, which the others redirect to.";
    };
    user = lib.mkOption {
      type = types.nonEmptyStr;
      default = "wordpress-${config.name}";
      description = "The user php-fpm and redis run as, which owns the site's files.";
    };
    db = lib.mkOption {
      type = types.nonEmptyStr;
      default = config.user;
      description = "The name of the site's database.";
    };
    dir = lib.mkOption {
      type = types.nonEmptyStr;
      default = "/srv/www/wordpress/${config.name}";
      description = "The directory with the site's files.";
    };
    backup = {
      startAt = lib.mkOption {
        type = types.nonEmptyStr;
        default = "*-*-* 05:00:00";
        description = "When the backup-target nodes back the site up, as a systemd calendar event.";
      };
      sshKey = lib.mkOption {
        type = types.nonEmptyStr;
        default = "id_${config.name}";
        description = ''
          The SSH key in /root/.ssh with which a backup-target node logs in to
          the app's node. Its public key is the node's
          fs/root/.ssh/<key>.pub.
        '';
      };
      repositories = lib.mkOption {
        type = types.listOf types.nonEmptyStr;
        default = [ ];
        description = ''
          The restic repositories the backup-target nodes back the site up to,
          by name. Each is a restic job,
          services.restic.backups.wordpress-<name>-<repo>, whose repositoryFile and passwordFile,
          and environmentFile if it needs one, whoever uses the service
          gives it.
        '';
      };
    };
  };
  config.roles = {
    proxy = ./proxy.nix;
    app = lib.mkMerge [
      ./app.nix
      # Does nothing unless a node plays the backup-target role.
      ./backup/source.nix
    ];
    db = ./db.nix;
    backup-target = ./backup/target.nix;
  };
}
