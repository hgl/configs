# Backs the site up. Every day, it copies the site's files with rsync, and
# streams its database dump, into /var/backup/wordpress/<name>, reading both
# through the app's node's read-only backup login (see source.nix). It then
# backs that copy up with restic to each repository in `backup.repositories`.
#
# Each repository is a restic job, services.restic.backups.wordpress-<name>-<repo>,
# like wordpress-blog-offsite.
#
# Where the secrets come from is up to whoever uses the service, which gives:
#
#   - each restic job its repositoryFile and passwordFile, and environmentFile
#     if it needs one
#   - wordpress-backup@<name>.service, which does the copying, the SSH key it
#     logs in with, as the credential ssh-key
#   - this node the app's node's SSH host key, in programs.ssh.knownHosts
{
  lib,
  pkgs,
  my,
  ...
}:
let
  cfg = my.service.config;
  name = "wordpress-${cfg.name}";
  dir = "/var/backup/wordpress/${cfg.name}";
  appNodes = lib.attrValues my.service.nodes.app;
  appNode = lib.head appNodes;
  host = appNode.config.networking.fqdn;
  login = "${name}-backup@${host}";
  ssh = "ssh -i $CREDENTIALS_DIRECTORY/ssh-key -o BatchMode=yes";
  job = repo: "${name}-${repo}";
in
{
  assertions = [
    {
      assertion = lib.length appNodes == 1;
      message = "Service ${my.service.name}: the backup-target role needs exactly one node playing the app role, but ${toString (lib.length appNodes)} do.";
    }
    {
      assertion = cfg.backup.repositories != [ ];
      message = "Service ${my.service.name}: the backup-target role needs a repository in `backup.repositories`.";
    }
  ];

  systemd.tmpfiles.rules = [
    "d /var/backup 0755 root root -"
    "d /var/backup/wordpress 0755 root root -"
    "d ${dir} 0700 root root -"
  ];

  systemd.services."wordpress-backup@${cfg.name}" = {
    description = "Copy the WordPress site ${my.service.name} from ${host} for backing up";
    startAt = cfg.backup.startAt;
    path = [
      pkgs.openssh
      pkgs.rsync
    ];
    # Back the copy up only once it's complete.
    onSuccess = map (repo: "restic-backups-${job repo}.service") cfg.backup.repositories;
    serviceConfig.Type = "oneshot";
    script = ''
      rsync --archive --delete --numeric-ids --rsh "${ssh}" \
        ${login}: ${dir}/files/
      ${ssh} ${login} dump >${dir}/db.sql.tmp
      mv ${dir}/db.sql.tmp ${dir}/db.sql
    '';
  };

  services.restic.backups = lib.genAttrs (map job cfg.backup.repositories) (_: {
    paths = [ dir ];
    extraBackupArgs = [
      "--tag"
      name
    ];
    # Started by the copy.
    timerConfig = null;
  });
}
