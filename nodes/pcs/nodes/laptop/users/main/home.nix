{
  lib,
  pkgs,
  my,
  ...
}:
{
  imports = [
    my.modules.go
    my.modules.node
    my.modules.python
    my.modules.karabiner
    my.modules.emacs-macport
    my.modules.vscode
    my.modules.ghostty
    my.modules.antigravity-cli
  ];
  home.file.".hushlogin".text = "";

  programs.ssh = {
    settings = {
      "vm-nixos" = {
        HostName = "vm-nixos.local";
        User = my.nodes.vm-nixos.meta.users.main.name;
      };
      # GitHub doesn't support post-quantum keys.
      "github.com" = {
        IdentityAgent = lib.toJSON "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock";
        IdentityFile = "~/.ssh/id_hgl_legacy.pub";
        IdentitiesOnly = true;
      };
      # The routers are slow to reach from outside China, but not from suk.
      "Match originalhost rcn,rcn.hgl.im,rcn-cx,rcn-cx.hgl.im exec \"test $(date +%%z) != +0800 && /usr/bin/nc -z -G 2 suk.hgl.im 22 2>/dev/null\"" =
        {
          ProxyJump = "suk.hgl.im";
        };
    };
  };

  home.packages = with pkgs; [
    my.pkgs.dnsclear
    mkalias
    tio
  ];
}
