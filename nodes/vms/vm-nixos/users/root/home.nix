{
  my,
  osConfig,
  ...
}:
{
  imports = [
    my.modules.fish
  ];

  home.stateVersion = osConfig.system.stateVersion;
}
