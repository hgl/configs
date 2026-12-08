{
  common =
    { lib, my, ... }:
    {
      system = lib.mkDefault "aarch64-linux";
      channel = lib.mkDefault "unstable";
      deploy = {
        targetHost = lib.mkDefault "root@${my.nodes.current.name}.local";
      };
    };
  vm-nixos =
    { lib, my, ... }:
    {
      install.targetHost = "root@192.168.64.21";
      users.main.name = "hgl";
    };
  vm-nixos-builder = {
    install.targetHost = "root@192.168.3.28";
    deploy.buildOnRemote = true;
  };
}
