{
  lib,
  pkgs,
  my,
  ...
}:
let
  hglKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICezYVapRivfpiaxOFG09uty365vyGDqXSGfFKvB54yG hgl"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDrXT3k9ISbCa/VRCjQynAegfMQ5KhNIeh2WmC3C876u hgl-phone"
  ];
  builderKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMFTNE97QDW/v8PgMZoZz7kalVJUKVyI7eypqJuUrkos root";

  # Make nixos installer accept ssh keys by running
  # curl -L <domain> | sudo sh
  keysScript = pkgs.writeText "keys" ''
    mkdir -p /root/.ssh
    cat <<EOF >/root/.ssh/authorized_keys
    ${lib.concatStringsSep "\n" hglKeys}
    EOF
  '';
  # Each NixOS host's names, as SSH connects to it.
  hostNames = {
    r0 = [ my.nodes.r0.config.networking.fqdn ];
    r1 = [ my.nodes.r1.config.networking.fqdn ];
    s0 = [ my.nodes.s0.config.networking.fqdn ];
    s1 = [ my.nodes.s1.config.networking.fqdn ];
    vm-nixos = [ "vm-nixos.local" ];
  };
in
lib.mkMerge (
  lib.optional
    (lib.elem my.node.name [
      "vm-nixos"
      "laptop"
      "laptop2"
    ])
    {
      users.users.${my.node.meta.users.main.name} = {
        openssh.authorizedKeys.keys = hglKeys;
      };
    }
  ++ lib.optional (my.node.meta.os == "nixos") {
    users.users.root = {
      openssh.authorizedKeys.keys = hglKeys;
    };

    services.openssh = {
      enable = true;
      # Only post-quantum algorithms, for the host key and the encryption.
      hostKeys = [
        {
          type = "mldsa44-ed25519";
          path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
        }
      ];
      settings = {
        KexAlgorithms = [
          "mlkem768x25519-sha256"
          "sntrup761x25519-sha512"
          "sntrup761x25519-sha512@openssh.com"
        ];
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };
  }
  ++ lib.optional (my.node.meta.os == "darwin") {
    users.users.root = {
      openssh.authorizedKeys.keys = hglKeys;
    };

    services.openssh = {
      enable = true;
      extraConfig = ''
        PasswordAuthentication no
        KbdInteractiveAuthentication no
      '';
    };
  }
  ++ lib.optional (my.node.name == "vm-nixos") {
    users.users.root = {
      openssh.authorizedKeys.keys = [ builderKey ];
    };
  }
  ++ lib.optional (my.node.groups ? servers) {
    services.nginx.virtualHosts.host.locations."= /keys".alias = keysScript;
  }
  ++ lib.optional (my.node.name == "s0") {
    services.nginx.virtualHosts.main.locations."= /keys".alias = keysScript;
  }
  ++ lib.optional (my.node.groups ? routers) {
    services.nginx.virtualHosts.host.locations."= /keys".alias = keysScript;
  }
  ++ [
    {
      programs.ssh.knownHosts = lib.mapAttrs (name: hostNames: {
        inherit hostNames;
        publicKeyFile = "${
          my.artifacts.ssh-host-key.hosts.${name}.pubkey.path
        }/etc/ssh/ssh_host_mldsa44_ed25519_key.pub";
      }) hostNames;
    }
  ]
)
