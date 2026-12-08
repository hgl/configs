{
  my,
  coreutils,
  util-linux,
  openssl,
  yq,
  gnused,
  nixverse,
}:
my.pkgs.writeShellScriptFile "mobileconfig" {
  path = ./mobileconfig.sh;
  runtimeInputs = [
    coreutils
    util-linux
    openssl
    yq
    gnused
    nixverse
    my.pkgs.cert
  ];
}
