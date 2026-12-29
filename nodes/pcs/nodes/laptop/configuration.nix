{
  config,
  pkgs,
  my,
  ...
}:
{
  imports = [
    my.modules.postgresql
    my.modules.emacs-macport
    ./utm.nix
  ];

  nix = {
    optimise.automatic = true;
    gc.automatic = true;
    settings = {
      extra-substituters = [ "https://hgl.cachix.org" ];
      extra-trusted-public-keys = [ "hgl.cachix.org-1:niFEnN9pxxWAvFsgbxCw9YaCdEfrDUV8wgWfS1HpK0M=" ];
    };
    distributedBuilds = true;
    buildMachines = [
      {
        hostName = "vm-nixos.local";
        systems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
      }
    ];
  };
  # To reach the builder, since macOS's own SSH doesn't support its
  # post-quantum host key.
  launchd.daemons.nix-daemon.path = [
    pkgs.openssh
    "/usr/bin:/bin:/usr/sbin:/sbin"
  ];
  nixpkgs.config.allowUnfree = true;

  security.pam.services.sudo_local = {
    enable = true;
    touchIdAuth = true;
    reattach = true;
  };

  # The open-source tailscaled, not the GUI app: only it can run Tailscale SSH
  # on macOS. SSH itself is a runtime pref: `sudo tailscale set --ssh`.
  services.tailscale.enable = true;

  programs._1password.enable = true;

  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_18_jit;
    authentication = ''
      local all all peer         map=main
      host  all all 127.0.0.1/32 scram-sha-256
      host  all all ::1/128      scram-sha-256
    '';
    identMap = ''
      main ${config.system.primaryUser} postgres
    '';
  };

  users.users = {
    ${my.node.meta.users.main.name}.home = "/Users/${my.node.meta.users.main.name}";
    root.home = "/var/root";
  };

  networking = {
    hostName = "hgl-laptop";
    computerName = "Glen’s Laptop";
  };

  system.primaryUser = my.node.meta.users.main.name;

  system.stateVersion = 6;
}
