{
  pkgs,
  bundles',
  ...
}:
{
  system.activationScripts.applications.text = ''
    ${pkgs.mkalias}/bin/mkalias ${bundles'.emacs.pkgs.emacs-macport}/Applications/Emacs.app /Applications/Emacs.app
  '';
}
