# The site's side of its backup, once a node plays the backup-target role: a
# user that can only read the site, which those nodes log in as. Its login
# only streams the database dump, or serves the site's files to rsync
# read-only. Whoever uses the service authorizes the SSH keys that can log in
# as it, wordpress-<name>-backup.
#
# Dumping the database needs the db role on this node, which app.nix asserts.
{
  config,
  lib,
  pkgs,
  my,
  ...
}:
let
  cfg = my.service.config;
  user = "wordpress-${cfg.name}-backup";
  serve = pkgs.writeShellApplication {
    name = "${user}-serve";
    runtimeInputs = [
      config.services.mysql.package
      pkgs.rrsync
    ];
    text = ''
      case "''${SSH_ORIGINAL_COMMAND:-}" in
      dump)
        exec mariadb-dump --single-transaction ${lib.escapeShellArg cfg.db}
        ;;
      "rsync --server --sender "*)
        exec rrsync -ro ${lib.escapeShellArg cfg.dir}
        ;;
      *)
        echo "Only \`dump\`, or reading the files with rsync, is allowed." >&2
        exit 1
        ;;
      esac
    '';
  };
in
lib.mkIf (my.service.nodes.backup-target != { }) {
  users.groups.${user} = { };
  users.users.${user} = {
    isSystemUser = true;
    group = user;
    # sshd runs the forced command through the user's shell.
    shell = pkgs.bash;
  };
  services.openssh.extraConfig = ''
    Match User ${user}
      ForceCommand ${lib.getExe serve}
      DisableForwarding yes
      PermitTTY no
      PermitUserRC no
  '';

  # Reading the site's files, including the ones created later.
  systemd.tmpfiles.rules = [ "A+ ${cfg.dir} - - - - u:${user}:rX,d:u:${user}:rX" ];

  # Only what dumping the database needs.
  services.mysql.ensureUsers = [
    {
      name = user;
      ensurePermissions = {
        "\\`${cfg.db}\\`.*" = "SELECT, LOCK TABLES, SHOW VIEW, TRIGGER, EVENT";
      };
    }
  ];
}
