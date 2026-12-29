# The SSH key nbhwj.com's backup-target nodes log in to its app's node with.
{ mkArtifact, openssh }:
mkArtifact {
  name = "wordpress-nbhwj-backup-key";
  outputs = {
    key = "secret";
    pubkey = "private";
  };
  nativeBuildInputs = [ openssh ];
  buildCommand = ''
    ssh-keygen -q -t mldsa44-ed25519 -N "" -C "" -f key
    mv key $key
    mv key.pub $pubkey
  '';
}
