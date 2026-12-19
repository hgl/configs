{
  system = "x86_64-linux";
  channel = "unstable";
  install = {
    targetHost = "root@nixos";
  };
  deploy = {
    targetHost = "root@laptop2";
  };
}
