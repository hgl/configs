{ my, ... }: {
  x86_64-linux = {
    nginx = my.nodes.sus.config.services.nginx.package;
    sops-install-secrets = my.nodes.sus.config.sops.package;
    strongswan = my.nodes.rcn.config.services.strongswan-swanctl.package;
  };
  aarch64-darwin = {
    emacs-macport = my.nodes.laptop.my.pkgs.emacs-macport;
  };
}
