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
      settings = {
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
)
