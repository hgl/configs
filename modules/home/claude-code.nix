{
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv) hostPlatform;
  # Does what https://claude.ai/install.sh does
  install = pkgs.writeShellApplication {
    name = "install-claude-code";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.jq
    ];
    text = ''
      platform=${if hostPlatform.isDarwin then "darwin" else "linux"}-${
        if hostPlatform.isAarch64 then "arm64" else "x64"
      }
      base=https://downloads.claude.ai/claude-code-releases
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      version=$(curl -fsSL "$base/latest")
      checksum=$(curl -fsSL "$base/$version/manifest.json" | jq -er ".platforms[\"$platform\"].checksum")
      curl -fsSL -o "$tmp/claude" "$base/$version/$platform/claude"
      sha256sum --quiet -c <<<"$checksum  $tmp/claude"
      chmod +x "$tmp/claude"
      "$tmp/claude" install
    '';
  };
in
{
  # Only installs it when it's missing. It updates itself from then on.
  home.activation.claude-code = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e $HOME/.local/bin/claude ]]; then
      run ${lib.getExe install} || warnEcho "Failed to install claude, the next activation tries again"
    fi
  '';
  programs.fish.functions.claude = {
    wraps = "claude";
    body = ''
      # Resume commands can already contain these flags. Add only missing
      # defaults, and preserve an explicit request to disable Chrome.
      set -l defaults
      if not contains -- --chrome $argv; and not contains -- --no-chrome $argv
          set -a defaults --chrome
      end
      if not contains -- --dangerously-skip-permissions $argv
          set -a defaults --dangerously-skip-permissions
      end
      command claude $defaults $argv
    '';
  };
}
