{
  pkgs',
  ...
}:
{
  home.packages = [ pkgs'.antigravity-cli ];
  programs.fish.functions.agy = {
    wraps = "agy";
    body = ''
      # Resume commands can already contain this flag. Add it only when missing.
      set -l defaults
      if not contains -- --dangerously-skip-permissions $argv
          set -a defaults --dangerously-skip-permissions
      end
      command agy $defaults $argv
    '';
  };
}
