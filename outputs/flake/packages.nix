{ my, ... }: {
  x86_64-linux = {
    dnsmasq = my.nodes.rcn.pkgs.dnsmasq;
    nftables = my.nodes.rcn.pkgs.nftables;
    nginx = my.nodes.sus.config.services.nginx.package;
    strongswan = my.nodes.rcn.config.services.strongswan-swanctl.package;
  };
  aarch64-darwin = {
    emacs-macport = my.nodes.laptop.my.pkgs.emacs-macport;
  };
}
