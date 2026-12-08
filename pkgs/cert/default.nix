{
  my,
  util-linux,
  openssl,
  cfssl,
  jq,
}:
my.pkgs.writeShellScriptFile "cert" {
  path = ./cert.sh;
  runtimeInputs = [
    util-linux
    openssl
    cfssl
    jq
  ];
}
