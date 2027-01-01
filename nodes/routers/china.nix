{ lib, ... }:
{
  time.timeZone = "Asia/Shanghai";
  networkd.hostNameAliases = [ "adguard" ];

  # Keep the alternate HTTP(S) ports on the two Chinese connections.
  networkd.interfaces.wan.nftables.chains.filter.input.filter = ''
    meta l4proto { tcp, udp } th dport { 2, 3 } accept comment "Allow alternate HTTP(S)"
  '';
  services.nginx = {
    commonHttpConfig = ''
      map $server_port $https_port {
        default "";
        3 2;
        80 443;
      }
    '';
    virtualHosts.http.extraConfig = ''
      return 301 https://$host:$https_port$request_uri;
    '';
    defaultListen = lib.mkBefore [
      {
        addr = "[::]";
        port = 2;
        ssl = true;
      }
    ];
    virtualHosts.http.listen = lib.mkBefore [
      {
        addr = "[::]";
        port = 3;
        extraParameters = [ "ipv6only=off" ];
      }
    ];
  };

  nix.settings.substituters = lib.mkForce [
    "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
  ];
  networking = {
    nameservers = [ "223.5.5.5" ];
    timeServers = [
      "ntp.aliyun.com"
      "ntp1.aliyun.com"
      "ntp2.aliyun.com"
      "ntp3.aliyun.com"
      "ntp4.aliyun.com"
      "ntp5.aliyun.com"
      "ntp6.aliyun.com"
      "ntp7.aliyun.com"
    ];
  };
}
