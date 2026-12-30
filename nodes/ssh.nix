{
  lib,
  pkgs,
  my,
  ...
}:
let
  hglKeys = [
    "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAtaMQ6vTCXu4NMmWu7tqXVYYbFK1AQpI6iGmomJIQN5b6KdZyIbOOdcfdscE5eW+hKj6wWAxaG9/NoBB9iakXt7dJw+DpWhPZik2ALrTg3QyI4lJx9JOymN+1G1l5bPy27QEhNIgs/iXmgPXkNXGS9pZegZuYMVjM9zNaqQgDg52knSW04ld/1H8Lhva5ASw4dGEXeBO0xDtOHx5TGerPB0f+04dTIKikUULdB/wi1GU3oJRxNzauYf40GUzn84Nlg/qj6mM6H7RvJvOCXsMRnRtwznSLhw94nzEfkFo1b1W7aw0mdh/rkBDGIGfqk4lZNf28GNRRlhPYXFs7BtLx+/WoR4I8OzORHrEZJiE+k9Q7GKsj7uybx/SU4KXbU/vdLaeb/OHy3gyym26lJ2+kQS1lY70lbu37RPKyRnh2SOtv5Vp36rprEYtI/bVrgQbTlcCEv29Hl8JZvGzrjzcr5R6mlHeG4Aq1EmN+q3QiskNmIXG9ilmkhXZa2O8Er2VddNHBkS1zCzNUhQ4invOAcr6yQVknpZUnBAI36gE1HEBW/ih9FHSpOq8yc/ses2n/Eledwh+maNdYS8pshFMkpA+7tlRfZ0DHSqeKL0kF6L6i3xA4sTkkojOQ+Vinri+upHY2eTFHLzR9PiogwI2yXodolwUmXtS8sNkrVmkdemy4Xgiz2nOVx2OGJGLSkErjIEHK1K4PhGkh9Ka7leNoH5Id3cs/SuFe889LL0J1uYsKib1mNd4kt+NJv1ZyXByL3XVSLX3uDemLhcxT5OGOWMnjZMfNZ/78tUrl3tO/Oj4Dd65VFbOI41PrX56jQkK3WN06eyvGJb4UeJcI7K8oTAEvPjVLTLSqnR2wLmscWIT1J2zq+DURIbclOxU2b/j73WQXWlnl4i3p4aWarZN2yJF45eAehI9wDqlOQ3hzAHY2tYXgBFU5QRlYSQh9gG4maoiOwWZ2YbE6vNp2Ts8s6zUxPMUbXW8zNJEOBnrc4aQLmhnn/pOMKKtnSAmKeZUsCprAMKdPCXNVwYY6h3XfFe3xCKAg9gzVuIaKBJxpzUM/hf0WWcQb/yJxup7J3fM3z7HxdJD81en1SLdRRGHJimEefk/fHX0qsXjIZ4ZTslMalVQrhCTf3DbciT4G6zwrqWe2oatpmyArEnupwBvu2YZxZCmWeVWtcYzzsqWDCypCxoIfG0jVwYYbW+pxBAyUVPDMt48tK3ykGbRFxbpJ+iLFa+LxK6/K7xY2l5rnV9TLTp3TZ2vWON3+0azHJb5EQxqkwbn8+uxLoUf88BFl1kPllzDn3P0aKNzOO2DJZ+uK81ja0kC6T5RJYBCFxfyA+hSNYHLo0XHF/CoO37zNK6X4THqfbxt7jD8f1XpsSjc+nL+NH9/BogKjSs/YqN/kmIiD8WgLTYcBY9FMy8P3+lvKHFYgnC42/uAqlchUGJa7dNb5jwecsZPXQjBc7hoOoCxbNkiBOYeqZ6OkZDsg1muDpAl8Qiju4LUYHc8sEIe4UQGmGeDXchjgalwE3v2o02ibS2Eom5gz95zFjWQAcUNoGc4WhzWhhmUfD2pBGVZMtX99yQLTAhR6kySK3U8owmyKFa3Wv+7sWE/kF898/VI5dVPCTmF201zKbc6xc82BwefBZL8H4k8m45BTWTJS/ln3JVXFM8QBZbM7WBOH2zfe2MNOb9b63yFnLAGtwA/2P4NgwPZB8cmHbo/0Ll/fuHbdeOd6zPQLdXsHUWqbpV0MyQycoESrzxjMJCq1IKuxDlhv/jZO5uDZXyfV9Vay hgl"
  ]
  # macOS's own SSH server doesn't support post-quantum keys.
  ++ lib.optional (
    my.node.meta.os == "darwin"
  ) "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICezYVapRivfpiaxOFG09uty365vyGDqXSGfFKvB54yG hgl";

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
    rcn = [ my.nodes.rcn.config.networking.fqdn ];
    rcn-cx = [ my.nodes.rcn-cx.config.networking.fqdn ];
    sus = [ my.nodes.sus.config.networking.fqdn ];
    suk = [ my.nodes.suk.config.networking.fqdn ];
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
      # Only post-quantum algorithms, for the host key, the login keys and the
      # encryption.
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
        PubkeyAcceptedAlgorithms = "ssh-mldsa44-ed25519";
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
  ++ lib.optional (my.node.groups ? servers) {
    services.nginx.virtualHosts.host.locations."= /keys".alias = keysScript;
  }
  ++ lib.optional (my.node.name == "sus") {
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
