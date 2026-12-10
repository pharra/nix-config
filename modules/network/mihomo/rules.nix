{
  lib,
  config,
  ...
}: let
  ruleBaseUrl = "https://gh-proxy.com/https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo";
  mkProviders = behavior: category: providers:
    lib.mapAttrs' (name: source:
      lib.nameValuePair name {
        type = "http";
        url = "${ruleBaseUrl}/${category}/${source}.mrs";
        path = "./rule_provider/${name}.mrs";
        interval = 86400;
        proxy = "DIRECT";
        format = "mrs";
        inherit behavior;
      })
    providers;
  domainProviders = {
    "domain-scholar-not-cn" = "category-scholar-!cn";
    "domain-microsoft-cn" = "microsoft@cn";
    "domain-blizzard" = "blizzard";
    "domain-apple" = "apple";
    "domain-apple-cn" = "apple-cn";
    "domain-ehentai" = "ehentai";
    "domain-github" = "github";
    "domain-twitch" = "twitch";
    "domain-twitter" = "twitter";
    "domain-youtube" = "youtube";
    "domain-google" = "google";
    "domain-google-cn" = "google-cn";
    "domain-telegram" = "telegram";
    "domain-netflix" = "netflix";
    "domain-tiktok" = "tiktok";
    "domain-bahamut" = "bahamut";
    "domain-spotify" = "spotify";
    "domain-pixiv" = "pixiv";
    "domain-steam-cn" = "steam@cn";
    "domain-steam" = "steam";
    "domain-onedrive" = "onedrive";
    "domain-microsoft" = "microsoft";
    "domain-non-cn" = "geolocation-!cn";
    "domain-cn" = "cn";
  };
  ipProviders = {
    "ip-google" = "google";
    "ip-netflix" = "netflix";
    "ip-telegram" = "telegram";
    "ip-twitter" = "twitter";
    "ip-private" = "private";
    "ip-cn" = "cn";
  };
in {
  services.mihomo.config.rule-providers = lib.mkIf config.services.mihomo.enable (
    mkProviders "domain" "geosite" domainProviders
    // mkProviders "ipcidr" "geoip" ipProviders
  );

  services.mihomo.config.rules = lib.mkIf config.services.mihomo.enable [
    "DOMAIN-SUFFIX,115.com,DIRECT"
    "DOMAIN-SUFFIX,azure.int4byte.com,AzureProxy"
    "DOMAIN-SUFFIX,int4byte.com,回家"
    "DOMAIN-SUFFIX,openh264.org,节点选择"
    "DOMAIN-SUFFIX,three.com.hk,节点选择"
    "DOMAIN-SUFFIX,cn.lgaccount.com,节点选择"
    "DOMAIN-SUFFIX,kxsw.org,节点选择"
    "DOMAIN-SUFFIX,looking-glass.io,节点选择"
    "DOMAIN-SUFFIX,usebottles.com,节点选择"
    "DOMAIN-SUFFIX,sehuatang.org,节点选择"
    "DOMAIN-SUFFIX,geotest.lbkrs.com,长桥网站"
    "RULE-SET,domain-twitch,节点选择"
    "RULE-SET,domain-scholar-not-cn,人工智能"
    "RULE-SET,domain-microsoft-cn,DIRECT"
    "RULE-SET,domain-apple-cn,DIRECT"
    "RULE-SET,domain-google-cn,DIRECT"
    "RULE-SET,domain-steam-cn,DIRECT"
    "RULE-SET,domain-blizzard,暴雪网站"
    "RULE-SET,domain-apple,苹果服务"
    "RULE-SET,domain-ehentai,节点选择"
    "RULE-SET,domain-github,Github"
    "RULE-SET,domain-twitter,国外媒体"
    "RULE-SET,domain-youtube,国外媒体"
    "RULE-SET,domain-google,国外媒体"
    "RULE-SET,domain-telegram,电报信息"
    "RULE-SET,domain-netflix,国外媒体"
    "RULE-SET,domain-tiktok,国外媒体"
    "RULE-SET,domain-bahamut,国外媒体"
    "RULE-SET,domain-spotify,国外媒体"
    "RULE-SET,domain-pixiv,国外媒体"
    "RULE-SET,domain-steam,国外媒体"
    "RULE-SET,domain-onedrive,微软服务"
    "RULE-SET,domain-microsoft,微软服务"
    "RULE-SET,domain-cn,DIRECT"
    "RULE-SET,domain-non-cn,节点选择"
    "RULE-SET,ip-google,国外媒体,no-resolve"
    "RULE-SET,ip-netflix,国外媒体,no-resolve"
    "RULE-SET,ip-telegram,电报信息,no-resolve"
    "RULE-SET,ip-twitter,国外媒体,no-resolve"
    "RULE-SET,ip-private,DIRECT,no-resolve"
    "RULE-SET,ip-cn,DIRECT,no-resolve"
    "IP-CIDR6,::1/128,DIRECT,no-resolve"
    "IP-CIDR6,fc00::/7,DIRECT,no-resolve"
    "IP-CIDR6,fe80::/10,DIRECT,no-resolve"
    "MATCH,其余网站"
  ];
}
