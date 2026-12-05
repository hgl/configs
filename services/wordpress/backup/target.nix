# Backs the site up. Every day, it copies the site's files with rsync, and
# streams its database dump, into /var/backup/wordpress/<name>, reading both
# through the app's node's read-only backup login (see source.nix). It then
# backs that copy up with restic to each repository in `backup.repositories`.
#
# Each repository is a restic job, services.restic.backups.wordpress-<name>-<repo>,
# like wordpress-blog-offsite. Whoever uses the service gives each job its
# repositoryFile and passwordFile, and environmentFile if it needs one, since
# where their secrets come from is up to them.
{
  lib,
  pkgs,
  nodes,
  service,
  ...
}:
let
  cfg = service.config;
  name = "wordpress-${cfg.name}";
  dir = "/var/backup/wordpress/${cfg.name}";
  appNodes = lib.attrValues nodes.services.${service.name}.roles.app.hosts;
  appNode = lib.head appNodes;
  host = appNode.config.networking.fqdn;
  login = "${name}-backup@${host}";
  ssh = "ssh -i /root/.ssh/${cfg.backup.sshKey} -o BatchMode=yes";
  # The app's node's host key, from its files, so that this node knows it.
  hostKey = lib.findFirst builtins.pathExists null [
    "${appNode.privatePath}/fs/etc/ssh/ssh_host_ed25519_key.pub"
    "${appNode.path}/fs/etc/ssh/ssh_host_ed25519_key.pub"
  ];
  job = repo: "${name}-${repo}";
in
{
  assertions = [
    {
      assertion = lib.length appNodes == 1;
      message = "Service ${service.name}: the backup-target role needs exactly one node playing the app role, but ${toString (lib.length appNodes)} do.";
    }
    {
      assertion = cfg.backup.repositories != [ ];
      message = "Service ${service.name}: the backup-target role needs a repository in `backup.repositories`.";
    }
    {
      assertion = hostKey != null;
      message = "Service ${service.name}: the app's node has no fs/etc/ssh/ssh_host_ed25519_key.pub, which the backup-target role needs to know its host key.";
    }
  ];

  # Copied into the store on its own, not as a path inside the repository.
  programs.ssh.knownHosts.${host}.publicKeyFile = lib.mkIf (hostKey != null) (
    builtins.path {
      path = hostKey;
      name = "${appNode.name}-ssh-host-key.pub";
    }
  );

  systemd.tmpfiles.rules = [
    "d /var/backup 0755 root root -"
    "d /var/backup/wordpress 0755 root root -"
    "d ${dir} 0700 root root -"
  ];

  systemd.services."wordpress-backup@${cfg.name}" = {
    description = "Copy the WordPress site ${service.name} from ${host} for backing up";
    startAt = cfg.backup.startAt;
    path = [
      pkgs.openssh
      pkgs.rsync
    ];
    # Back the copy up only once it's complete.
    onSuccess = map (repo: "restic-backups-${job repo}.service") cfg.backup.repositories;
    serviceConfig.Type = "oneshot";
    script = ''
      rsync --archive --delete --numeric-ids --rsh ${lib.escapeShellArg ssh} \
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
