{
  lib,
  pkgs,
  my,
  ...
}:
{
  imports = [
    my.modules.fish
    my.modules.ghostty
    my.modules.claude-code
    my.modules.codex
  ];
  xdg = {
    enable = true;
  };

  home.file.".ssh/id_hgl_legacy.pub".text =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICezYVapRivfpiaxOFG09uty365vyGDqXSGfFKvB54yG";
  home.activation.sshSessionsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p -m 700 "$HOME/.ssh/sessions"
  '';
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ControlMaster = "auto";
        ControlPersist = "10m";
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        ControlPath = "~/.ssh/sessions/%r@%n:%p";
        SendEnv = [
          "COLORTERM"
          "TERM_PROGRAM"
          "TERM_PROGRAM_VERSION"
        ];
      };
    };
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    ignores = [
      ".DS_Store"
      ".vscode"
      "*.code-workspace"
      ".direnv"
    ];
    settings = {
      init.defaultBranch = "main";
      user = {
        name = "Glen Huang";
        signingkey = "~/.ssh/id_hgl_legacy.pub";
      };
      push.autoSetupRemote = true;
    };
  };

  programs.helix = {
    enable = true;
    defaultEditor = true;
    settings = {
      keys = {
        normal = {
          "Cmd-s" = ":write";
        };
      };
    };
    languages = {
      language = [
        {
          name = "nix";
          auto-format = true;
          language-servers = [ "nil" ];
        }
      ];
      language-server.nil = {
        command = "nil";
        config = {
          formatting = {
            command = [ "nixfmt" ];
          };
        };
      };
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    stdlib = ''
      declare -A direnv_layout_dirs
      direnv_layout_dir() {
        local hash
        hash=$(${pkgs.coreutils}/bin/sha1sum - <<< "$PWD" | ${pkgs.coreutils}/bin/head -c40)
        local path=''${PWD//[^a-zA-Z0-9]/-}
        local dir=''${XDG_CACHE_HOME:-$HOME/.cache}/direnv/layouts/$hash$path
        echo "''${direnv_layout_dirs[$PWD]:="$dir"}"
      }
    '';
  };

  programs.nushell = {
    enable = true;
  };

  programs.neovim = {
    enable = true;
    extraConfig = ''
      set number relativenumber
    '';
  };

  # vim-full 9.2.1164 fails to build on darwin (GTK2 GUI: no member 'scale'
  # in 'struct Gui'), and nothing is cached. Re-enable once nixpkgs fixes it.
  programs.vim = {
    enable = false;
  };

  # Where Claude Code, Codex and Antigravity install themselves
  home.sessionPath = [ "$HOME/.local/bin" ];

  home.packages = with pkgs; [
    my.pkgs.serve
    my.pkgs.init
    my.pkgs.llm
    coreutils
    gnused
    gawk
    gnumake
    gnutar
    wget
    curl
    jq
    openssl
    rsync
    dig
    openssh
    bash
    ripgrep
    ffmpeg
    pstree
    iperf
    age
    awscli2
    gh
    lazygit
    yazi

    nil
    nixfmt
    shfmt
    shellcheck

    dive # debug docker image

    llama-cpp

    unzip
    cachix
    restic
    rclone
    delve
    vimgolf
    findutils

    # xterm-256color terminfo shipped by apple doesn't contain italic control
    # code, install this package gives a more complete xterm-256color terminfo
    ncurses

    android-tools
    weechat
    mozjpeg
  ];

  home.stateVersion = "26.11";
}
