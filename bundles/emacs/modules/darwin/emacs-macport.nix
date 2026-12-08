{
  pkgs,
  my,
  ...
}:
{
  system.activationScripts.applications.text = ''
    ${pkgs.mkalias}/bin/mkalias ${my.pkgs.emacs-macport}/Applications/Emacs.app /Applications/Emacs.app
  '';
}
