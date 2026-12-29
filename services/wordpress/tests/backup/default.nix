# The site is backed up: a backup-target machine copies its files and database
# through the app's read-only backup login, and backs the copy up with restic.
#
# The backup machine's secrets are in nodes/backup, as a host's are, which
# sops-nix decrypts with the test's own age key, nodes/backup/age-keys.txt. As a
# service using WordPress would, the backup machine gives the repository's
# restic job its files, from those secrets, and the copying its login key. That
# and the server's host key are the snakeoil SSH key of nixpkgs' tests.
{
  pkgs,
  my,
  ...
}:
let
  sshKeys = import "${pkgs.path}/nixos/tests/ssh-keys.nix" pkgs;
  # WordPress with test settings. Everything is named after the instance's
  # name, `wordpress`.
  site = my.services.wordpress.extendModules {
    modules = [
      {
        domains = [ "example.test" ];
        backup = {
          repositories = [ "local" ];
        };
      }
    ];
  };
in
{
  name = "wordpress-backup";

  nodes.server = {
    imports = with site.config.roles; [
      proxy
      app
      db
    ];
    # For the fully qualified name the backup machine reaches it by.
    networking.domain = "test";
    services.openssh.enable = true;
    services.mysql.package = pkgs.mariadb;
    security.acme = {
      acceptTerms = true;
      defaults.email = "admin@example.test";
    };
    environment.etc."ssh/ssh_host_ed25519_key" = {
      source = sshKeys.snakeOilEd25519PrivateKey;
      mode = "0600";
    };
    users.users.wordpress-wordpress-backup.openssh.authorizedKeys.keys = [
      sshKeys.snakeOilEd25519PublicKey
    ];
  };

  nodes.backup =
    { config, ... }:
    {
      imports = [
        site.config.roles.backup-target
        my.inputs'.sops-nix.modules.sops
      ];
      sops = {
        defaultSopsFile = ./nodes/backup/secrets/default.yaml;
        age.keyFile = "/run/age-keys.txt";
        secrets = {
          testRepo = { };
          testPassword = { };
          testEnv = { };
        };
        templates."local.env".content = ''
          TEST_VAR=${config.sops.placeholder.testEnv}
        '';
      };
      programs.ssh.knownHosts."server.test".publicKey = sshKeys.snakeOilEd25519PublicKey;
      systemd.services."wordpress-backup@wordpress".serviceConfig.LoadCredential = [
        "ssh-key:${sshKeys.snakeOilEd25519PrivateKey}"
      ];
      services.restic.backups.wordpress-wordpress-local = {
        repositoryFile = config.sops.secrets.testRepo.path;
        passwordFile = config.sops.secrets.testPassword.path;
        environmentFile = config.sops.templates."local.env".path;
      };
      # Like sops-nix's own tests: the key is in place before sops-nix sets up
      # the secrets.
      system.activationScripts.ageKey.text = ''
        install -m 0600 ${./nodes/backup/age-keys.txt} /run/age-keys.txt
      '';
      system.activationScripts.setupSecrets.deps = [ "ageKey" ];
      environment.systemPackages = [ pkgs.restic ];
    };

  testScript =
    { nodes, ... }:
    let
      inherit (nodes.backup.sops) secrets templates;
    in
    ''
      name = "wordpress-wordpress"
      user = f"{name}-backup"
      db = f"\\`{name}\\`"
      login = f"ssh -i /root/.ssh/id_test -o BatchMode=yes {user}@server.test"
      site = "/srv/www/wordpress/wordpress"
      copy = "/var/backup/wordpress/wordpress"
      job = f"restic-{name}-local"

      start_all()
      server.wait_for_unit("mysql.service")
      server.wait_for_unit("sshd.service")

      # Created after boot, so their read access comes from the default ACL.
      server.succeed(
          f"echo '<?php echo 1;' >{site}/index.php",
          f"echo secret >{site}/wp-config.php && chmod 640 {site}/wp-config.php",
          f"mkdir -p {site}/wp-content/uploads && echo image >{site}/wp-content/uploads/a.jpg",
          f"mariadb -e \"CREATE TABLE {db}.posts (title TEXT); INSERT INTO {db}.posts VALUES ('hello backup')\"",
      )

      backup.wait_for_unit("multi-user.target")

      with subtest("sops-nix decrypts the repository's secrets and renders its environment"):
          backup.succeed("grep -qx TEST_VAR=x ${templates."local.env".path}")
          backup.succeed(
              "install -D -m 0600 ${sshKeys.snakeOilEd25519PrivateKey} /root/.ssh/id_test",
              "restic --repository-file ${secrets.testRepo.path} --password-file ${secrets.testPassword.path} init",
          )

      with subtest("the backup user can read the site, but not change it"):
          server.succeed(f"runuser -u {user} -- cat {site}/wp-config.php {site}/wp-content/uploads/a.jpg")
          server.fail(f"runuser -u {user} -- touch {site}/new")
          server.fail(f"runuser -u {user} -- mariadb -e 'DROP TABLE `{name}`.posts'")
          server.succeed(f"runuser -u {user} -- mariadb -e 'SELECT * FROM `{name}`.posts'")

      with subtest("the copy gets the files and the dump, and restic backs it up"):
          backup.succeed("systemctl start wordpress-backup@wordpress.service")
          assert backup.succeed(f"cat {copy}/files/wp-config.php").strip() == "secret"
          backup.succeed(f"test -f {copy}/files/wp-content/uploads/a.jpg")
          backup.succeed(f"grep -q 'hello backup' {copy}/db.sql")
          backup.wait_until_succeeds(f"{job} snapshots --tag {name} --json | grep -q '\"id\"'")
          listing = backup.succeed(f"{job} ls latest")
          assert f"{copy}/files/wp-config.php" in listing, listing
          assert f"{copy}/db.sql" in listing, listing

      with subtest("files deleted from the site leave the copy"):
          server.succeed(f"rm {site}/index.php")
          backup.succeed("systemctl start wordpress-backup@wordpress.service")
          backup.fail(f"test -e {copy}/files/index.php")

      with subtest("the login only reads"):
          backup.fail(f"{login} 'rm -rf {site}'")
          backup.fail(f"{login} 'dump; touch /tmp/pwned'")
          server.fail("test -e /tmp/pwned")
          backup.fail(f"rsync -e 'ssh -i /root/.ssh/id_test -o BatchMode=yes' /etc/hostname {user}@server.test:./pushed")
          server.fail(f"test -e {site}/pushed")
          server.succeed(f"test -d {site}")
    '';
}
