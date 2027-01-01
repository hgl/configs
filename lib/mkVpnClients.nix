# Select the same accounts for credential generation, client profiles and
# server configuration. Each Xray credential belongs to one device and one exit.
lib: clients:
let
  exits = {
    suk = "UK";
    sus = "US";
  };
  checked = lib.mapAttrs (
    name:
    {
      ipsec ? null,
      xray ? [ ],
      disabled ? false,
    }:
    assert lib.assertMsg (
      builtins.match "[A-Za-z0-9][A-Za-z0-9_-]*" name != null
    ) "Invalid VPN client name: ${name}";
    assert lib.assertMsg (
      ipsec == null
      || lib.elem ipsec.group [
        "admins"
        "users"
        "guests"
      ]
    ) "Invalid IPsec group for ${name}";
    assert lib.assertMsg (
      lib.all (server: exits ? ${server}) xray && lib.unique xray == xray
    ) "Invalid or duplicate Xray exit for ${name}";
    {
      inherit ipsec xray disabled;
    }
  ) clients;
in
{
  # Disabled clients still need their original certificate for the CRL.
  ipsec = lib.mapAttrs (
    _: client: client.ipsec // { disabled = client.disabled || !(client.ipsec.enable or true); }
  ) (lib.filterAttrs (_: client: client.ipsec != null) checked);
  xray = lib.mapAttrs (
    name: client:
    lib.genAttrs client.xray (server: {
      artifact = "xray-client-${name}-${server}";
      label = exits.${server};
    })
  ) (lib.filterAttrs (_: client: !client.disabled && client.xray != [ ]) checked);
}
