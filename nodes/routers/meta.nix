{ lib, my, ... }:
{
  system = lib.mkDefault "x86_64-linux";
  channel = lib.mkDefault "unstable";
  deploy = {
    # Activating can change a router's address, which DNS then has to catch up with.
    confirmTimeout = lib.mkDefault 300;
    targetHost = lib.mkDefault "root@${my.node.config.networking.fqdn}";
  };
}
