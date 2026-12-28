{
  pkgs,
  my,
  ...
}:
let
  buildGoModule = pkgs.buildGoModule;
in
{
  cert = my.pkgs.cert;
  llm = my.pkgs.llm;
  mobileconfig = my.pkgs.mobileconfig;
  nixverse = my.inputs'.nixverse.packages.nixverse;
  tailscale-utils = my.pkgs.tailscale-utils.override { inherit buildGoModule; };
}
