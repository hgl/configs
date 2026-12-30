{ config, lib, ... }:
let
  mkLink = config.lib.file.mkOutOfStoreSymlink;
  dir = "${config.home.homeDirectory}/dev/${
    lib.optionalString (config.home.username != "hgl") "hgl/"
  }configs/modules/home/karabiner";
in
{
  xdg.configFile."karabiner/assets/complex_modifications".source = mkLink dir;
}
