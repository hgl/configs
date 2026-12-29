# nbhwj.com, a WordPress site, backed up to two S3 repositories.
#
# Its backup-target role uses these sops secrets, which the nodes playing it
# define, for each repository n, from 1 to `repos`:
#
#   backupNbhwjRepo<n>           the repository's location
#   backupNbhwjRepo<n>Password   its password
#   backupNbhwjKeyID<n>          its S3 access key ID
#   backupNbhwjKey<n>            its S3 secret access key
{ lib, ... }:
let
  repos = 2;
  # Each repository's number n, from 1, as a string, mapped to a list, or
  # to attribute sets merged into one.
  mapRepos = f: lib.genList (i: f (toString (i + 1))) repos;
  genRepoAttrs = f: lib.mergeAttrsList (mapRepos f);
in
{
  imports = [ ../wordpress ];
  name = "nbhwj";
  domains = [
    "nbhwj.com"
    "www.nbhwj.com"
  ];
  backup.repositories = mapRepos (n: "repo${n}");
  # The backup-target nodes' login, whose key is an artifact.
  roles.app =
    { my, ... }:
    {
      users.users."wordpress-${my.service.config.name}-backup".openssh.authorizedKeys.keyFiles = [
        my.artifacts.wordpress-nbhwj-backup-key.pubkey.path
      ];
    };
  roles.backup-target =
    { config, my, ... }:
    let
      # A secret the node must define.
      required =
        attrs: name:
        attrs.${name}
          or (throw "Service ${my.service.name}: the backup-target role needs the sops secret `${name}`, which the node must define.");
      secret = required config.sops.secrets;
      placeholder = required config.sops.placeholder;
    in
    {
      sops.secrets.backupNbhwjSSHKey = my.artifacts.wordpress-nbhwj-backup-key.key.sopsSecret;
      systemd.services."wordpress-backup@${my.service.config.name}".serviceConfig.LoadCredential = [
        "ssh-key:${config.sops.secrets.backupNbhwjSSHKey.path}"
      ];
      services.restic.backups = genRepoAttrs (n: {
        "wordpress-${my.service.config.name}-repo${n}" = {
          repositoryFile = (secret "backupNbhwjRepo${n}").path;
          passwordFile = (secret "backupNbhwjRepo${n}Password").path;
          environmentFile = config.sops.templates."${my.service.config.name}-repo${n}.env".path;
        };
      });
      sops.templates = genRepoAttrs (n: {
        "${my.service.config.name}-repo${n}.env".content = ''
          AWS_ACCESS_KEY_ID=${placeholder "backupNbhwjKeyID${n}"}
          AWS_SECRET_ACCESS_KEY=${placeholder "backupNbhwjKey${n}"}
        '';
      });
    };
}
