{
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv) hostPlatform;
  # Does what https://antigravity.google/cli/install.sh does, except for
  # `agy install`, which edits the shells' config files. The manifest is always
  # the latest version's, and is also where agy looks for updates.
  install = pkgs.writeShellApplication {
    name = "install-antigravity-cli";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.gnutar
      pkgs.gzip
      pkgs.jq
    ];
    text = ''
      platform=${if hostPlatform.isDarwin then "darwin" else "linux"}_${
        if hostPlatform.isAarch64 then "arm64" else "amd64"
      }
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      manifest=$(curl -fsSL "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/$platform.json")
      curl -fsSL -o "$tmp/agy.tar.gz" "$(jq -er .url <<<"$manifest")"
      sha512sum --quiet -c <<<"$(jq -er .sha512 <<<"$manifest")  $tmp/agy.tar.gz"
      tar -xzf "$tmp/agy.tar.gz" -C "$tmp" antigravity
      install -D -m 755 "$tmp/antigravity" "$HOME/.local/bin/agy"
    '';
  };
in
{
  # Only installs it when it's missing. It updates itself from then on.
  home.activation.antigravity-cli = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e $HOME/.local/bin/agy ]]; then
      run ${lib.getExe install} || warnEcho "Failed to install agy, the next activation tries again"
    fi
  '';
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
