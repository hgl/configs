{
  my,
  ...
}:
{
  programs.codex = {
    enable = true;
    package = my.pkgs.codex;
  };
  programs.fish.shellAliases.codex = "codex --yolo --no-daemon";
}
