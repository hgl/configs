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
    (lib.elem my.nodes.current.name [
      "vm-nixos"
      "laptop"
      "laptop2"
    ])
    {
      users.users.${my.nodes.current.users.main.name} = {
        openssh.authorizedKeys.keys = hglKeys;
      };
    }
  ++ lib.optional (my.nodes.current.os == "nixos") {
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
  ++ lib.optional (my.nodes.current.os == "darwin") {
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
  ++ lib.optional (my.nodes.current.name == "vm-nixos") {
    users.users.root = {
      openssh.authorizedKeys.keys = [ builderKey ];
    };
  }
  ++ lib.optional (my.nodes.current.groups ? servers) {
    services.nginx.virtualHosts.host.locations."= /keys".alias = keysScript;
  }
  ++ lib.optional (my.nodes.current.name == "s0") {
    services.nginx.virtualHosts.main.locations."= /keys".alias = keysScript;
  }
  ++ lib.optional (my.nodes.current.groups ? routers) {
    services.nginx.virtualHosts.host.locations."= /keys".alias = keysScript;
  }
)
