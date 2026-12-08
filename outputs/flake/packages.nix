{ my, ... }: {
  x86_64-linux = {
    dnsmasq = my.nodes.hosts.r0.pkgs.dnsmasq;
    nftables = my.nodes.hosts.r0.pkgs.nftables;
    nginx = my.nodes.hosts.s0.config.services.nginx.package;
    strongswan = my.nodes.hosts.r0.config.services.strongswan-swanctl.package;
  };
  aarch64-linux = {
    codex = my.nodes.hosts.vm-nixos.config.home-manager.users.hgl.programs.codex.package;
    claude-code = my.nodes.hosts.vm-nixos.config.home-manager.users.hgl.programs.claude-code.package;
  };
  aarch64-darwin = {
    emacs-macport = my.nodes.hosts.laptop.my.pkgs.emacs-macport;
    codex = my.nodes.hosts.laptop.my.pkgs.codex;
    claude-code = my.nodes.hosts.laptop.my.pkgs.claude-code;
  };
}
