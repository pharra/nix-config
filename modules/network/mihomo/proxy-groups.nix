{
  lib,
  config,
  ...
}: let
  FilterHy = "^(?=.*(花云)).*$";
  FilterAzure = "^(?=.*(Azure)).*$";

  Select = {
    type = "select";
    url = "https://www.gstatic.com/generate_204";
    disable-udp = false;
    hidden = false;
    lazy = true;
    include-all = true;
  };

  Fallback = {
    type = "fallback";
    url = "https://www.gstatic.com/generate_204";
    interval = 300;
    disable-udp = false;
    hidden = false;
    include-all = true;
  };

  Auto = {
    type = "url-test";
    url = "https://www.gstatic.com/generate_204";
    interval = 300;
    tolerance = 50;
    disable-udp = false;
    hidden = false;
    include-all = true;
  };

  SelectProxies = [
    "节点选择"
    "DIRECT"
    "花云Fallback"
    "花云"
    "Azure"
  ];
in {
  services.mihomo.config.proxy-groups = lib.mkIf config.services.mihomo.enable [
    {
      name = "节点选择";
      type = "select";
      proxies = [
        "自动选择"
        "手动选择"
        "DIRECT"
      ];
      url = "https://www.gstatic.com/generate_204";
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Global.png";
    }

    (Select
      // {
        name = "花云";
        filter = FilterHy;
      })

    (Select
      // {
        name = "Azure";
        filter = FilterAzure;
      })

    (
      Fallback
      // {
        name = "花云Fallback";
        filter = FilterHy;
      }
    )

    (Select
      // {
        name = "手动选择";
        icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Static.png";
      })

    {
      name = "自动选择";
      type = "select";
      proxies = [
        "花云"
        "花云Fallback"
        "Azure"
      ];
      url = "https://www.gstatic.com/generate_204";
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Urltest.png";
    }

    {
      name = "回家";
      type = "select";
      proxies = [
        "DIRECT"
        "Azure"
        "AzureProxy"
      ];
      url = "https://www.gstatic.com/generate_204";
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Urltest.png";
    }

    {
      name = "AzureProxy";
      type = "select";
      proxies = [
        "DIRECT"
        "花云"
      ];
    }

    {
      name = "电报信息";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Telegram.png";
    }

    {
      name = "人工智能";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/OpenAI.png";
    }

    {
      name = "苹果服务";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Apple.png";
    }

    {
      name = "Github";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Microsoft.png";
    }

    {
      name = "长桥网站";
      type = "select";
      proxies = SelectProxies;
    }

    {
      name = "微软服务";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Microsoft.png";
    }

    {
      name = "暴雪网站";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Netease.png";
    }

    {
      name = "国外媒体";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Streaming.png";
    }

    {
      name = "其余网站";
      type = "select";
      proxies = SelectProxies;
      icon = "https://testingcf.jsdelivr.net/gh/Orz-3/mini@master/Color/Netease.png";
    }
  ];
}
