{
  lib,
  pkgs,
  my,
  ...
}:
{
  imports = [
    my.modules.sopsAgeKeys
    my.modules.go
    my.modules.node
    my.modules.python
    my.modules.karabiner
    my.modules.emacs-macport
    my.modules.vscode
    my.modules.ghostty
    my.modules.antigravity-cli
  ];
  home.file = {
    ".hushlogin".text = "";
    ".ssh/id_ed25519.pub".text =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICezYVapRivfpiaxOFG09uty365vyGDqXSGfFKvB54yG";
  };

  programs.ssh = {
    settings = {
      "vm-nixos" = {
        HostName = "vm-nixos.local";
        User = my.nodes.hosts.vm-nixos.users.main.name;
        IdentityFile = "~/.ssh/id_ed25519.pub";
        IdentitiesOnly = true;
      };
      "*" = {
        IdentityAgent = lib.toJSON "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
      };
    };
  };

  home.packages = with pkgs; [
    my.pkgs.dnsclear
    mkalias
    tio
  ];
}
