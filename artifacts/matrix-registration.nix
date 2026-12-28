# The secret for registering accounts on the Matrix server from its command
# line. Replacing it doesn't affect the existing ones.
{ mkArtifact, openssl }:
mkArtifact {
  name = "matrix-registration";
  outputs.secret = "secret";
  nativeBuildInputs = [ openssl ];
  # Without a newline, since it's put inside a line of Synapse's config.
  buildCommand = ''
    printf %s "$(openssl rand -hex 32)" >$secret
  '';
}
