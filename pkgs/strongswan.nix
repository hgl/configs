# nixpkgs' strongswan with only the plugins the routers use, built as a single
# static binary. Version, source, and patches come from nixpkgs.
{
  lib,
  stdenv,
  strongswan,
  openssl,
  gmp,
  systemdLibs,
  python3,
}:
strongswan.overrideAttrs (prev: {
  # configure needs python to resolve plugin constructors in a static build
  nativeBuildInputs = prev.nativeBuildInputs ++ [ python3 ];
  buildInputs = [
    openssl
    gmp
    systemdLibs
  ];
  NIX_LDFLAGS = lib.optionalString stdenv.cc.isGNU "-lgcc_s";
  configureFlags = [
    "--sysconfdir=/etc"
    "--with-systemdsystemunitdir=${placeholder "out"}/etc/systemd/system"
    "--disable-defaults"
    "--disable-shared"
    "--enable-static"
    "--enable-monolithic"
    "--enable-systemd"
    "--enable-ikev2"
    "--enable-nonce"
    "--enable-swanctl"
    "--enable-kernel-netlink"
    "--enable-openssl"
    "--enable-pem"
    "--enable-socket-default"
    "--enable-vici"
    "--enable-x509"
    "--enable-pkcs1"
    "--enable-revocation"
  ];
})
