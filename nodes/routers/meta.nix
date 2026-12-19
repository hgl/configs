{ lib, my, ... }:
{
  system = lib.mkDefault "x86_64-linux";
  channel = lib.mkDefault "unstable";
  deploy = {
    useSubstitutes = lib.mkDefault false;
    targetHost = lib.mkDefault "root@${my.node.config.networking.fqdn}";
  };
}
