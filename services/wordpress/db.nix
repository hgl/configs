# The site's database, which only its user can use.
{ service, ... }:
let
  cfg = service.config;
in
{
  services.mysql = {
    enable = true;
    ensureDatabases = [ cfg.db ];
    ensureUsers = [
      {
        name = cfg.user;
        ensurePermissions = {
          "\\`${cfg.db}\\`.*" = "ALL PRIVILEGES";
        };
      }
    ];
  };
}
