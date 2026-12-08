{
  my,
  pkgs,
  ...
}:
{
  default = pkgs.mkShellNoCC {
    name = "shell";
    packages = my.outputs'.devShellPackages;
  };
}
