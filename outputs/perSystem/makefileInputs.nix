{ pkgs, my, ... }:
with pkgs;
[
  openssh
  cfssl
  yq
  coreutils
  util-linux # needs uuidgen
  my.outputs'.packages.cert
  my.outputs'.packages.key-cert-match
  my.outputs'.packages.mobileconfig
  my.outputs'.packages.tailscale-utils
  my.outputs'.packages.nixverse
]
