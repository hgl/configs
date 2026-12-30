{
  pkgs,
  my,
  ...
}:
let
  buildGoModule = pkgs.buildGoModule;
in
{
  nixverse = my.inputs'.nixverse.packages.nixverse;
  tailscale-utils = my.pkgs.tailscale-utils.override { inherit buildGoModule; };
}
