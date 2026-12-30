{ pkgs, my, ... }:
{
  imports = [
    ./utm-vf.nix
    # ./gui-greetd.nix
    # ./gui-hyprland.nix
  ];
  # It has no sops-nix secrets, but its files include some.
  system.extraDependencies = [
    my.artifacts.age-key
    my.artifacts.ssh-host-key
  ];

  boot = {
    loader = {
      timeout = 0;
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
    };
  };

  nix = {
    settings = {
      trusted-users = [ "root" ];
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
    optimise = {
      automatic = true;
      persistent = true;
    };
  };
  nixpkgs = {
    config.allowUnfree = true;
  };

  time.timeZone = "Asia/Shanghai";

  users.mutableUsers = false;
  users.users = {
    root = {
      shell = pkgs.fish;
    };
    ${my.node.meta.users.main.name} = {
      isNormalUser = true;
      shell = pkgs.fish;
      extraGroups = [ "wheel" ];
      hashedPassword = "$y$j9T$6SctxtQXGdvDNL3I2l/NA0$O..svrSGZtmzyQ9D2f9KRh.J28tT096OV4dgOYaiPX1";
    };
  };
  programs.fish.enable = true;
  # Runs Claude Code, which is built for other distributions
  programs.nix-ld.enable = true;

  services.openssh.settings.AcceptEnv = [
    "COLORTERM"
    "TERM_PROGRAM"
    "TERM_PROGRAM_VERSION"
  ];

  networking = {
    useDHCP = false;
    firewall.enable = false;
  };
  systemd.network = {
    enable = true;
    networks."99-default" = {
      matchConfig = {
        Name = "*";
      };
      networkConfig = {
        DHCP = true;
        MulticastDNS = true;
      };
    };
  };

  documentation.enable = false;
  environment.systemPackages = with pkgs; [
    ghostty.terminfo
  ];

  system.stateVersion = "24.05";
}
