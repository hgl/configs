{ my, ... }: {
  x86_64-linux = {
    dnsmasq = my.nodes.rcn.pkgs.dnsmasq;
    nftables = my.nodes.rcn.pkgs.nftables;
    nginx = my.nodes.sus.config.services.nginx.package;
    strongswan = my.nodes.rcn.config.services.strongswan-swanctl.package;
  };
  aarch64-linux = {
    codex = my.nodes.vm-nixos.config.home-manager.users.hgl.programs.codex.package;
    claude-code = my.nodes.vm-nixos.config.home-manager.users.hgl.programs.claude-code.package;
  };
  aarch64-darwin = {
    emacs-macport = my.nodes.laptop.my.pkgs.emacs-macport;
    codex = my.nodes.laptop.my.pkgs.codex;
    claude-code = my.nodes.laptop.my.pkgs.claude-code;
  };
}
