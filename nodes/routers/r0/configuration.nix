{ services', ... }:
{
  imports = [
    services'.wordpress-nbhwj.config.roles.backup-target
  ];
  # What wordpress-nbhwj's backup-target role uses.
  sops.secrets = {
    backupNbhwjRepo1 = { };
    backupNbhwjRepo1Password = { };
    backupNbhwjKeyID1 = { };
    backupNbhwjKey1 = { };
    backupNbhwjRepo2 = { };
    backupNbhwjRepo2Password = { };
    backupNbhwjKeyID2 = { };
    backupNbhwjKey2 = { };
  };
}
