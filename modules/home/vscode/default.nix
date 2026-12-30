{ config, lib, ... }:
let
  mkLink = config.lib.file.mkOutOfStoreSymlink;
  settingsFile = "${config.home.homeDirectory}/dev/${
    lib.optionalString (config.home.username != "hgl") "hgl/"
  }configs/modules/home/vscode/settings.json";
in
{
  home.file."Library/Application Support/Code/User/settings.json".source = mkLink settingsFile;
  home.sessionPath = [
    "/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
  ];
}
