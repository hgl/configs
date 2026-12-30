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
    linux-builder = {
      enable = true;
      package = pkgs.darwin.linux-builder-vz;
      systems = [
        "aarch64-linux"
        "x86_64-linux"
      ];
      # No kvm, which needs an M3.
      supportedFeatures = [
        "benchmark"
        "big-parallel"
      ];
      config.virtualisation = {
        cores = 8;
        darwin-builder = {
          memorySize = 8 * 1024;
          diskSize = 100 * 1024;
        };
      };
    };
  };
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
