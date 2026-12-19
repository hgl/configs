{ lib, my, ... }:
{
  system = lib.mkDefault "aarch64-linux";
  channel = lib.mkDefault "unstable";
  deploy = {
    targetHost = lib.mkDefault "root@${my.node.name}.local";
  };
}
