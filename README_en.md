<h1 align="center">openwrt-daede</h1>

<p align="center">All-in-one package for OpenWrt: the <b>dae</b> core + <b>daed</b> companion + <b>luci-app-daede</b> admin interface.</p>

<p align="center">English · <a href="README.md">中文</a></p>

<div align="center">
  <a href="https://github.com/kenzok8/openwrt-daede/releases"><img alt="Release" src="https://img.shields.io/github/v/release/kenzok8/openwrt-daede?style=flat-square&label=release"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/kenzok8/openwrt-daede/total?style=flat-square&label=downloads"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/kenzok8/openwrt-daede/main?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/stargazers"><img alt="GitHub stars" src="https://img.shields.io/github/stars/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/issues?q=is%3Aissue+is%3Aclosed"><img alt="Closed issues" src="https://img.shields.io/github/issues-closed/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://github.com/kenzok8/openwrt-daede/blob/main/LICENSE"><img alt="License" src="https://img.shields.io/github/license/kenzok8/openwrt-daede?style=flat-square"></a>
  <a href="https://t.me/kenzok8_op"><img alt="Telegram" src="https://img.shields.io/badge/Telegram-Group-26A5E4?style=flat-square&logo=telegram&logoColor=white"></a>
</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/kenzok8/kenzok8/main/screenshot/daede/dae-logo.png" height="88" alt="dae">
  &nbsp;&nbsp;&nbsp;
  <img src="https://raw.githubusercontent.com/daeuniverse/daed/main/apps/web/public/logo-rounded.png" height="88" alt="daed">
</p>

## What is this

| Component | Description |
| :--- | :--- |
| **dae** | A high-performance transparent proxy core based on eBPF. Traffic is split in kernel space, so direct traffic costs almost nothing — a good fit as the main proxy on a software router |
| **daed** | The "web dashboard" distribution of dae (daed app + dae-wing + dae core + embedded frontend), graphical management out of the box |
| **luci-app-daede** | A unified admin interface: **one UCI config drives both dae and daed**, so switching cores needs no reinstall |

## Supported targets

| Architecture | SDK | Package format |
| :--- | :--- | :--- |
| `x86_64` · `i386_pentium4` | 24.10 / 25.12 | ipk / apk |
| `aarch64_generic` · `aarch64_cortex-a53` · `aarch64_cortex-a72` | 24.10 / 25.12 | ipk / apk |
| `arm_cortex-a7_neon-vfpv4` · `arm_cortex-a9` · `arm_cortex-a9_neon` | 24.10 / 25.12 | ipk / apk |

8 architectures × 2 SDKs = 16 build targets (see the `release.yml` matrix). armv7 builds with the `vmlinux-arm.h` patch ported from [sbwml/openwrt_helloworld](https://github.com/sbwml/openwrt_helloworld), which fixes trace eBPF compilation.

- System requirements: OpenWrt 24.10 / 25.12 (25.12 recommended); the kernel must support XDP sockets (the dae / daed Makefiles depend on `KERNEL_XDP_SOCKETS`).
- Need firmware with BTF built in: build it online with [`kenzok8/imagebuilder`](https://github.com/kenzok8/imagebuilder), whose kernels already enable BTF.

## Screenshots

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

## Install

```bash
wget -O - https://cdn.jsdelivr.net/gh/kenzok8/openwrt-daede@main/scripts/install.sh | ash
```

Installs `dae`, `daed` and LuCI by default; for `daed` only, replace the final `ash` with `DAEDE_CORE=daed ash`.

To upgrade, run the same command again. To upgrade online from LuCI's Updates page, set up the feed first as described in the [docs](https://kenzok8.github.io/openwrt-daede/install.html#feed). If downloads are slow, use another mirror: replace `ash` with `GITHUB_PROXY_PREFIX=https://your-mirror/ ash`.

### Uninstall

```bash
wget -O - https://cdn.jsdelivr.net/gh/kenzok8/openwrt-daede@main/scripts/uninstall.sh | ash
```

Removes the LuCI app and the dae / daed cores. Config is kept by default; to delete it too, replace the final `ash` with `DAEDE_PURGE=1 ash`.

## Usage

1. After installing, go to LuCI → Services → daede
2. Pick a backend (dae or daed) — both backends share the same eBPF mount points and **cannot run at the same time**; LuCI stops the other one automatically when you switch
3. Import your config and start the service

📖 **Docs site**: [kenzok8.github.io/openwrt-daede](https://kenzok8.github.io/openwrt-daede/) — install, subscriptions, groups, routing, DNS and FAQ.
📖 **Beginner tutorial**: [dae backend guide](https://github.com/kenzok8/openwrt-daede/wiki) — how to fill in subscriptions, nodes, groups, routing and DNS, plus common questions in one article.

## Dependencies

| Package | Description |
| :--- | :--- |
| `ca-bundle` | CA certificate bundle (subscription fetches, dashboard HTTPS checks) |
| `curl` | Download tool (Geo data updates, proxy connectivity checks) |
| `kmod-sched-core` / `kmod-sched-bpf` | eBPF traffic scheduling (kernel-space split mount points) |
| `kmod-veth` | Virtual Ethernet devices (the dae0 dataplane) |
| `v2ray-geoip` / `v2ray-geosite` | GeoIP / GeoSite routing data; the install script downloads them from the feed |
| `vmlinux-btf` | Optional: supplies BTF when the kernel has none built in (Makefile option, defaults to kernel BTF) |
| `luci-base` | LuCI runtime dependency |

See `dae/Makefile`, `daed/Makefile` and `luci-app-daede/Makefile` for the full dependency lists. `luci-app-daede` pulls the `daed` backend by default (the backend choice in its Makefile; `dae` can be selected instead).

### Kernel BTF (required for CO-RE eBPF)

dae / daed use CO-RE eBPF and need kernel BTF at runtime (`/sys/kernel/btf/vmlinux`). Kernels built with `CONFIG_DEBUG_INFO_BTF` ship it (ImmortalWrt 25.12 and the like); official OpenWrt, online ImageBuilder and similar firmware often **do not**, and daed then fails to start.

Remedies:

- Install a matching **[kenzok8/vmlinux-btf](https://github.com/kenzok8/vmlinux-btf)** package to supply BTF (the one-click install script also downloads the matching-architecture package from the feed and installs it alongside; the script takes the first entry in the feed listing and does not match on `uname -r` exactly)
- Or flash firmware with a BTF-enabled kernel: **[kenzok8/imagebuilder](https://github.com/kenzok8/imagebuilder)** (generated online, kernel already has BTF)

<details>
<summary><b>How the core is built</b></summary>

- **dae core**: the [olicesx](https://github.com/olicesx) performance fork as baseline, with official [daeuniverse/dae](https://github.com/daeuniverse/dae) `main` merged on top
- **Compiler**: PGO profile (`ci/default.pgo`) + the Go 1.27 inliner and SIMD, statically linked
- **Reproducible**: every upstream commit is pinned in `ci/pins.env`; sources are frozen as archives under `dae-src` / `daed-src` in this repo, with `PKG_HASH` recorded

See [ci/PERF-PATCHES.md](ci/PERF-PATCHES.md) for patches and dependency sources.

</details>

<details>
<summary><b>Maintainer release flow</b></summary>

To publish a code fix manually, run "Sync and release dae/daed" in Actions and select the `current` lane, then wait for the candidate checks and the 16-target build to pass. Retest the built packages on a test device, then in "Promote verified daede candidate" enter only the candidate SHA from the run summary. Promotion reuses the verified packages and waits for the public feed aggregation to finish. Running `release.yml` alone only builds candidate packages and never updates the public feed.

Scheduled upstream syncs still check, verify and auto-promote on the `core` / `perf` lanes; `ENABLE_UNATTENDED_RELEASE` controls whether the scheduled run auto-publishes, and does not affect manual `current` candidate builds.

</details>

## Credits

- [dae](https://github.com/daeuniverse/dae) — high-performance transparent proxy
- [daed](https://github.com/daeuniverse/daed) — dashboard-enhanced dae

## License

See the LICENSE file in the repo.
