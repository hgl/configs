{ lib, pkgs, my, ... }:
{
  hardware.graphics.enable = true;
  programs.regreet = {
    enable = true;
  };
  services.greetd.settings = {
    default_session.user = my.node.meta.users.main.name;
    initial_session = {
      command = lib.getExe pkgs.hyprland;
      user = my.node.meta.users.main.name;
    };
  };
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };
}
