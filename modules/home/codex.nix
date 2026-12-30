{
  lib,
  pkgs,
  ...
}:
let
  inherit (pkgs.stdenv) hostPlatform;
  # Creates the files https://chatgpt.com/codex/install.sh does, which
  # `codex update` relies on
  install = pkgs.writeShellApplication {
    name = "install-codex";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.gnutar
      pkgs.gzip
      pkgs.jq
    ];
    text = ''
      target=${hostPlatform.parsed.cpu.name}-${
        if hostPlatform.isDarwin then "apple-darwin" else "unknown-linux-musl"
      }
      root=$HOME/.codex/packages/standalone
      tmp=$(mktemp -d)
      trap 'rm -rf "$tmp"' EXIT

      asset=$(
        curl -fsSL https://releases.openai.com/codex/channels/latest |
          jq -e ".assets[] | select(.name == \"codex-package-$target.tar.gz\")"
      )
      url=$(jq -er .browser_download_url <<<"$asset")
      checksum=$(jq -er '.digest | ltrimstr("sha256:")' <<<"$asset")
      curl -fsSL -o "$tmp/codex.tar.gz" "$url"
      sha256sum --quiet -c <<<"$checksum  $tmp/codex.tar.gz"
      mkdir "$tmp/release"
      tar -xzf "$tmp/codex.tar.gz" -C "$tmp/release"
      ln -s bin/codex "$tmp/release/codex"

      release=$(jq -er .version "$tmp/release/codex-package.json")-$target
      mkdir -p "$root/releases" "$HOME/.local/bin"
      rm -rf "$root/releases/$release"
      mv "$tmp/release" "$root/releases/$release"
      ln -sfn "$root/releases/$release" "$root/current"
      printf %s "$release" >"$root/auto-update-version"
      ln -sf "$root/current/bin/codex-code-mode-host" "$HOME/.local/bin/codex-code-mode-host"
      ln -sf "$root/current/bin/codex" "$HOME/.local/bin/codex"
    '';
  };
in
{
  # Only installs it when it's missing. It updates itself from then on.
  home.activation.codex = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ ! -e $HOME/.local/bin/codex ]]; then
      run ${lib.getExe install} || warnEcho "Failed to install codex, the next activation tries again"
    fi
  '';
  programs.fish.shellAliases.codex = "codex --yolo";
}
