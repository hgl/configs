{
  my,
  coreutils,
  util-linux,
  openssl,
  gnused,
}:
my.pkgs.writeShellScriptFile "mobileconfig" {
  path = ./mobileconfig.sh;
  runtimeInputs = [
    coreutils
    util-linux
    openssl
    gnused
    my.pkgs.cert
  ];
}
