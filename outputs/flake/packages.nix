{ nodes, ... }: {
  x86_64-linux = {
    dnsmasq = nodes.hosts.r0.pkgs.dnsmasq;
    nftables = nodes.hosts.r0.pkgs.nftables;
    nginx = nodes.hosts.s0.config.services.nginx.package;
    strongswan = nodes.hosts.r0.config.services.strongswan-swanctl.package;
  };
  aarch64-linux = {
    codex = nodes.hosts.vm-nixos.config.home-manager.users.hgl.programs.codex.package;
    claude-code = nodes.hosts.vm-nixos.config.home-manager.users.hgl.programs.claude-code.package;
  };
  aarch64-darwin = {
    emacs-macport = nodes.hosts.laptop.pkgs'.emacs-macport;
    codex = nodes.hosts.laptop.pkgs'.codex;
    claude-code = nodes.hosts.laptop.pkgs'.claude-code;
  };
}
