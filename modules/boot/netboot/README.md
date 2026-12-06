# zed 的网络启动（netboot）链路

zed 这台机器除了本地启动，还有"从网络盘启动"的两条路径。这是本仓库最难一眼看懂的部分，
因为它横跨 `hosts/`、`lib/`、`modules/boot/` 三层，而且宿主和 guest 的配置写在不同文件里。

## 两条路径

| | 路径 A：zed 自己走网络启动 | 路径 B：在 homelab 上跑一个 zed guest |
| --- | --- | --- |
| 配置名 | `zed_net`（就是 zed 这台机器，只是引导方式不同） | 不是独立配置：它是 homelab 配置求值过程中生成的一个 NixOS system |
| 怎么组装 | `hosts/machines.nix` 的 `zed_net` 条目：`[./zed, netboot.nvmfRoot {iscsi = netboot.iscsiBoot;}, netboot.efiFromIscsi]` | `hosts/homelab/guest.nix` 里 `zedGuestSystem = mkZedGuest {inherit nixpkgs;}` |
| 生成器 | `modules/boot/netboot/netboot.nix` 的覆盖片段（NVMF root / iSCSI EFI） | `modules/boot/netboot/mkZedGuest.nix`（NFS root + NVMF root 的 zed guest 系统） |
| 现状 | **活的**：CI 里会编译 `zed_net.config.system.build.toplevel` | **目前没在服务**：homelab 上 `services.pharra.ipxe-host.nfs.enable = false`，见下 |

两条路径共用 `modules/boot/netboot/netboot.nix` 里的同一份覆盖片段（NVMF RDMA 地址/端口/target、iSCSI 引导参数、
zfs pool 名、`/boot/efi` 的来源），所以改地址只需要改那一个文件。

## 宿主侧（homelab 需要提供什么）

| 文件 | 负责 |
| --- | --- |
| `hosts/homelab/default.nix` 的 `services.pharra.ipxe-host` | iPXE 引导入口：`iscsi.items` 里按 MAC 匹配 guest（`9c:52:f8:8e:dd:d8` / `58:47:ca:79:85:1c`），指向 iSCSI target `iqn.2016-06.io.spdk:zednetefi` |
| `modules/boot/netboot/ipxe-host/` | 真正的实现：`ipxe-server.nix` 起静态 web 服务（`:8080`）并生成 iPXE 菜单/引导段、防火墙端口；`guest-datasets.nix` 负责 NFS guest 的 ZFS 数据集与导出；`guests.nix` 算每个 guest 的内核/initrd 路径 |
| `modules/storage/spdk-container/` | 提供 NVMF / iSCSI target（容器里的 `spdk_tgt`，配置文件默认 `/home/<user>/spdk/rdma_config.json`，可用 `configFile` 选项改） |
| `modules/network/dhcp-server/` | 给 guest 发地址（`services.pharra.dhcp-server`，网段与静态主机在 `hosts/homelab/default.nix` 里） |

## guest 侧（zed 需要什么）

| 文件 / 选项 | 负责 |
| --- | --- |
| `modules/boot/netboot/boot-over-nvmf/`（`services.nvmf-root.*`） | guest 侧的根文件系统编排：NVMF(RDMA) root + iSCSI 引导，含 initrd 网络骨架 |
| `modules/boot/netboot/boot-over-nfs/`（`services.nfs-root.*`） | 同上但走 NFS root（当前只有路径 B 会用） |
| `modules/boot/netboot-root-common.nix` | 上面两个模块共用的 initrd 网络骨架（选项、wait-online、networkd 接管、等对端可达的 oneshot） |
| `modules/boot/nvmf/`（`boot.nvmf.*`） | NVMF initiator 的内核/工具层（`multiAddress` / `address` / `port` / `target`） |
| `modules/boot/netboot/iscsi-root/`（`boot.iscsi-root.*`） | 从 iSCSI 根盘启动的 initrd 支持；**注意**它是 nixpkgs `root-initiator.nix` 的本地副本，选项路径故意不叫 `boot.iscsi-initiator`（nixpkgs 自己声明了它，同名会撞车） |

## 想改某样东西，改哪个文件

| 想改 | 改这里 |
| --- | --- |
| guest 的 MAC、iSCSI target 名 | `hosts/homelab/default.nix` 的 `services.pharra.ipxe-host.iscsi.items` |
| NVMF 的地址 / 端口 / target、zfs pool 名、`/boot/efi` 来源 | `modules/boot/netboot/netboot.nix`（两条路径共用） |
| guest 系统的模块组成（哪个 build 变体、带哪些覆盖） | `modules/boot/netboot/mkZedGuest.nix`（路径 B）／`hosts/machines.nix` 的 `zed_net` 条目（路径 A） |
| iPXE 菜单长什么样、引导段怎么写 | `modules/boot/netboot/ipxe-host/ipxe-server.nix` |
| 给 guest 发地址的网段 | `hosts/homelab/default.nix` 的 `services.pharra.dhcp-server.networks` |

## 两个容易踩的点

1. **路径 B 现在是"准备了但没启用"**：`hosts/homelab/default.nix` 里写着
   `nfs.guests.zed.system = zedGuestSystem`，但同一个块里 `nfs.enable = false`。
   由于 Nix 是惰性的，`zedGuestSystem` 在当前 homelab 配置里**根本不会被求值**
   —— 也就是说改了 `modules/boot/netboot/mkZedGuest.nix` 却看不出任何变化是正常的。
   要让这条路径生效：把 `nfs.enable` 打开（并把 guest 的 MAC 填进 `guests.zed.macs`），
   之后 iPXE 菜单里才会出现 NFS 引导项、`ipxe/zed/{bzImage,initrd}` 资产才会生成。
2. **改这条链之后，务必至少做一次强制求值**（`nix eval` 单个配置的 toplevel drvPath），
   而不要只看 `attrNames` —— 惰性求值下，很多错误（比如模块里变量没绑定）
   只有在真正算 drv 的时候才会暴露。

## 第三条路径：pixiecore 引导纯内存机器（bare）

zed 那两条走 iPXE + 网络盘，`bare` 是另一回事：纯内存机器（`/` 与 `/nix` 全在 tmpfs），
没有磁盘、也不需要网络根，只要把内核 + 自包含 initrd 递给它。
homelab 用 `services.pharra.pixiecore-host`（`modules/boot/netboot/pixiecore-host/`）做这件事。

| 文件 / 选项 | 负责 |
| --- | --- |
| `modules/boot/netboot/pixiecore-host/` | pixiecore（API 模式 + proxyDHCP）+ 一个 30 行的 MAC → 引导描述 API |
| `modules/boot/netboot/mkNetbootSystem.nix` | 在 homelab 的求值里实例化 `hosts/bare`，拿到它的 kernel 与 netboot initrd |
| `hosts/homelab/default.nix` | `services.pharra.pixiecore-host.guests.bare.{system,macs}`（`bareMacs` 就在同文件顶部） |
| `hosts/bare/default.nix` | netboot 格式的文件系统布局（`/nix-store.squashfs` 整个塞进 initrd） |

为什么是 API 模式而不是 `pixiecore boot <kernel> <initrd>`：静态模式会应答**所有** PXE 客户端；
API 模式下 pixiecore 只为 `guests` 里登记的 MAC 服务，没登记的机器（比如 zed）完全不受影响。
既然同一张 LAN 上还有可能跑 iPXE，这一点是必需的。另外 `--dhcp-no-bind`（proxyDHCP）
让地址仍然由 dnsmasq 分配，pixiecore 只补引导信息，不抢 67 端口。

对应的 dnsmasq 侧也有约束：`hosts/homelab/network.nix` 里 iPXE 的 `dhcp-boot` 带了
`tag:zednet`，只有 zed 的 MAC（`staticHosts` 里打了 `tags = ["zednet"]`）会收到 iPXE 选项，
其他机器不会和 pixiecore 抢同一台客户端的引导应答。

验证方式（本地不用真机也能跑通整条链）：

```bash
# 1) 生成的 MAC 表长什么样
nix eval --raw .#nixosConfigurations.homelab.config.environment.etc."pixiecore/machines.json".source | xargs cat

# 2) 用一个桥 + dnsmasq + pixiecore + qemu 的 PXE 网卡走一遍
#    （pixiecore 起在 8082，API 在 127.0.0.1:8081，qemu 的 MAC 要和 machines.json 对上）
```

踩过的点：`init` 必须来自**同一个** toplevel（`init=<toplevel>/init`），否则 switch-root 后
找不到对应的 store 路径；`console=ttyS0` 之类的调试参数可以用 `guests.<name>.extraKernelParams` 加。
