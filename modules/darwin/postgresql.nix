# Extends nix-darwin's services.postgresql module instead of replacing it.
#
# The upstream launchd user agent runs as the primary user, so it can't create
# the default dataDir under the root-owned /var/lib. Create it here, before the
# user agents are loaded.
{ config, lib, ... }:
let
  cfg = config.services.postgresql;
  dataDir = lib.escapeShellArg cfg.dataDir;
in
{
  config = lib.mkIf cfg.enable {
    system.activationScripts.userLaunchd.text = lib.mkBefore ''
      if [[ ! -d ${dataDir} ]]; then
        mkdir -p ${dataDir}
        chown ${lib.escapeShellArg config.system.primaryUser} ${dataDir}
      fi
    '';
  };
}
