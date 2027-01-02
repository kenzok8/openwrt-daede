<h1 align="center">openwrt-daede</h1>

<p align="center">OpenWrt 一体包：<b>dae</b> 内核 + <b>daed</b> 配套 + <b>luci-app-daede</b> 管理界面。</p>

<p align="center"><a href="README_en.md">English</a> · 中文</p>

<div align="center">
  <a href="https://github.com/kenzok8/openwrt-daede/releases"><img alt="Release" src="https://img.shields.io/github/v/release/kenzok8/openwrt-daede?style=flat-square&label=release"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/kenzok8/openwrt-daede/total?style=flat-square&label=downloads"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/kenzok8/openwrt-daede/main?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/stargazers"><img alt="GitHub stars" src="https://img.shields.io/github/stars/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/issues?q=is%3Aissue+is%3Aclosed"><img alt="Closed issues" src="https://img.shields.io/github/issues-closed/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/blob/main/LICENSE"><img alt="License" src="https://img.shields.io/github/license/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://t.me/kenzok8_op"><img alt="Telegram" src="https://img.shields.io/badge/Telegram-%E4%BA%A4%E6%B5%81%E7%BE%A4-26A5E4?style=flat-square&logo=telegram&logoColor=white"></a>
</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/dae-logo.png" height="88" alt="dae">
  &nbsp;&nbsp;&nbsp;
  <img src="https://raw.githubusercontent.com/daeuniverse/daed/main/apps/web/public/logo-rounded.png" height="88" alt="daed">
</p>

## 这是什么

| 组件 | 说明 |
| :--- | :--- |
| **dae** | 基于 eBPF 的高性能透明代理内核。流量在内核态分流，直连流量几乎零开销，适合做软路由主力代理 |
| **daed** | dae 的「带 Web 面板」发行版（daed app + dae-wing + dae 核心 + 内嵌前端），开箱即用的图形化管理 |
| **luci-app-daede** | 统一管理界面，**同一套 UCI 配置同时适配 dae 和 daed**，内核切换无需重装 |

## 支持范围

| 架构 | SDK | 包格式 |
| :--- | :--- | :--- |
| `x86_64` · `i386_pentium4` | 24.10 / 25.12 | ipk / apk |
| `aarch64_generic` · `aarch64_cortex-a53` · `aarch64_cortex-a72` | 24.10 / 25.12 | ipk / apk |
| `arm_cortex-a7_neon-vfpv4` · `arm_cortex-a9` · `arm_cortex-a9_neon` | 24.10 / 25.12 | ipk / apk |

8 架构 × 2 SDK = 16 个构建目标（见 `release.yml` 矩阵）。armv7 通过移植 [sbwml/openwrt_helloworld](https://github.com/sbwml/openwrt_helloworld) 的 `vmlinux-arm.h` 补丁解决 trace eBPF 编译问题。

- 系统要求：OpenWrt 24.10 / 25.12（推荐 25.12）；内核需支持 XDP sockets（dae / daed 的 Makefile 依赖 `KERNEL_XDP_SOCKETS`）。
- 需要带 BTF 的固件：可用 [`kenzok8/imagebuilder`](https://github.com/kenzok8/imagebuilder) 在线构建，内核已开 BTF。

## 界面预览

<details open>
<summary><b>Desktop Screenshots</b></summary>
<br>
<table>
<tr>
<td align="center"><b>dae Config</b><br><img width="400" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/dae-config.png"></td>
<td align="center"><b>daed Config</b><br><img width="400" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/daed-config.png"></td>
</tr>
<tr>
<td align="center"><b>Updates</b><br><img width="400" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/daede-updates.png"></td>
<td align="center"><b>Log</b><br><img width="400" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/daede-log.png"></td>
</tr>
</table>
</details>

<details>
<summary><b>Mobile Screenshots</b></summary>
<br>
<table>
<tr>
<td align="center"><b>Config</b><br><img width="200" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/mobile-daede-config.png"></td>
<td align="center"><b>Updates</b><br><img width="200" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/mobile-daede-updates.png"></td>
<td align="center"><b>Log</b><br><img width="200" src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/mobile-daede-log.png"></td>
</tr>
</table>
</details>

## 安装

```bash
wget -O - https://cdn.jsdelivr.net/gh/kenzok8/openwrt-daede@main/scripts/install.sh | ash
```

默认安装 `dae`、`daed` 和 LuCI；只要 `daed`：把末尾的 `ash` 换成 `DAEDE_CORE=daed ash`。

升级：重跑上面的命令。想在 LuCI「更新」页在线升级，先按[文档](https://kenzok8.github.io/openwrt-daede/install.html#feed)配置软件源。下载慢可换加速站：把 `ash` 换成 `GITHUB_PROXY_PREFIX=https://你的加速站/ ash`。

### 卸载

```bash
wget -O - https://cdn.jsdelivr.net/gh/kenzok8/openwrt-daede@main/scripts/uninstall.sh | ash
```

会卸载界面和 dae / daed 核心，默认保留配置；连配置一起删：把末尾的 `ash` 换成 `DAEDE_PURGE=1 ash`。

## 使用

1. 安装后进入 LuCI「服务 → daede」
2. 选择后端（dae 或 daed）—— 两个后端共用同一套 eBPF 挂载点，**不能同时运行**，切换时 LuCI 会自动停掉另一个
3. 导入配置文件并启动

📖 **文档站**：[kenzok8.github.io/openwrt-daede](https://kenzok8.github.io/openwrt-daede/) —— 安装、订阅、分组、路由、DNS 与常见问题。
📖 **新手教程**：[dae 后端使用指南](https://github.com/kenzok8/openwrt-daede/wiki) —— 订阅、节点、分组、路由、DNS 怎么填，常见问题一篇讲清。

## 依赖

| 包名 | 说明 |
| :--- | :--- |
| `ca-bundle` | CA 证书包（订阅拉取、面板 HTTPS 校验） |
| `curl` | 下载工具（地理数据更新、代理连通性检查） |
| `kmod-sched-core` / `kmod-sched-bpf` | eBPF 流量调度（内核态分流挂载点） |
| `kmod-veth` | 虚拟以太网设备（dae0 数据面） |
| `v2ray-geoip` / `v2ray-geosite` | 路由 GeoIP / GeoSite 数据；安装脚本会从软件源下载 |
| `vmlinux-btf` | 可选：内核无内置 BTF 时补 BTF（Makefile 选项，默认用内核 BTF） |
| `luci-base` | LuCI 运行依赖 |

完整依赖见 `dae/Makefile`、`daed/Makefile` 与 `luci-app-daede/Makefile`。`luci-app-daede` 默认拉 `daed` 后端（Makefile 的 backend choice，可改选 `dae`）。

### 内核 BTF（eBPF CO-RE 必需）

dae / daed 用 CO-RE eBPF，运行时需要内核 BTF（`/sys/kernel/btf/vmlinux`）。开了 `CONFIG_DEBUG_INFO_BTF` 的内核自带（ImmortalWrt 25.12 等）；官方 OpenWrt、在线 ImageBuilder 等固件常**未开**，daed 会启动失败。

补救方式：

- 装匹配内核的 **[kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf)** 包补上 BTF（一键安装脚本会从软件源顺带下载对应架构的包一并安装；脚本取源内列表首个，不按 `uname -r` 精确匹配）
- 或刷带 BTF 内核的固件：**[kenzok8/imagebuilder](https://github.com/kenzok8/imagebuilder)**（在线生成，内核已开 BTF）

<details>
<summary><b>内核构建说明</b></summary>

- **dae 核心**：以 [olicesx](https://github.com/olicesx) 的性能 fork 为基线，合并 [daeuniverse/dae](https://github.com/daeuniverse/dae) 官方 `main`
- **编译优化**：PGO 采样档（`ci/default.pgo`）+ Go 1.27 新内联器与 SIMD，静态链接
- **可复现**：所有上游提交锁定在 `ci/pins.env`，源码冻结成本仓库 `dae-src` / `daed-src` 下的归档并写入 `PKG_HASH`

补丁与依赖来源详见 [ci/PERF-PATCHES.md](ci/PERF-PATCHES.md)。

</details>

<details>
<summary><b>维护者发布</b></summary>

手动发布代码修复时，在 Actions 的「Sync and release dae/daed」中选择 `current`，等待候选检查和 16 目标构建成功。用该次构建的包在测试设备上复测后，在「Promote verified daede candidate」中只填写运行摘要里的候选 SHA。晋升会复用已验证的包，并等待公开源聚合完成。`release.yml` 单独运行只构建候选包，不会更新公开源。

定时上游同步仍按 `core` / `perf` 检查、验证和自动晋升；`ENABLE_UNATTENDED_RELEASE` 控制定时自动发布，不影响手动 `current` 候选构建。

</details>

## 致谢

- [dae](https://github.com/daeuniverse/dae) — 高性能透明代理
- [daed](https://github.com/daeuniverse/daed) — dae 的 Dashboard 增强版

## 许可证

见仓库内 LICENSE 文件。
