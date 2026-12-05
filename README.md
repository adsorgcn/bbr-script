# Linux BBR / BBRv3 一键加速脚本 (XanMod 内核 & TCP 网络优化)

<div align="center">

[![GitHub Stars](https://img.shields.io/github/stars/adsorgcn/bbr-script?style=flat-square&logo=github)](https://github.com/adsorgcn/bbr-script/stargazers)
[![Latest Release](https://img.shields.io/github/v/release/adsorgcn/bbr-script?style=flat-square&color=blue)](https://github.com/adsorgcn/bbr-script/releases)
[![CI Status](https://img.shields.io/github/actions/workflow/status/adsorgcn/bbr-script/auto-release.yml?branch=main&style=flat-square&label=CI)](https://github.com/adsorgcn/bbr-script/actions)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](./LICENSE)
[![OS](https://img.shields.io/badge/Linux-Debian%20|%20Ubuntu%20|%20Rocky%20|%20AlmaLinux%20|%20CentOS-orange?style=flat-square)](#系统兼容矩阵)

**30 秒开启 Linux 原生 BBR · 一键安装官方 XanMod BBRv3 内核 · 内存自适应 TCP 调优 · 国内外源自动分流**

**中文文档** · **[English Documentation](./README_EN.md)**

</div>

<p align="center">
  <img src="./assets/terminal-preview.png" alt="Linux BBR and XanMod BBRv3 One-Click Script Preview" width="880" />
</p>

---

## 一键运行命令

**交互式菜单（自动检测内核与依赖，新手直接跑这条）：**

```bash
bash <(curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh)
```

备用 `wget` 命令：

```bash
wget -O newbbr.sh https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh && sudo bash newbbr.sh
```

**无人值守与自动化命令（适合批量装机、Cloud-Init 与 AI Agent）：**

```bash
# 一键静默开启原生 BBR + 内存自适应 TCP 调优（不弹交互确认）
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --auto

# Debian / Ubuntu (x86_64) 自动识别 CPU 指令集一键安装官方 XanMod BBRv3 内核
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --bbrv3

# 免 root 输出结构化 JSON 状态（供巡检脚本或 AI Agent 直接读取）
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | bash -s -- --json
```

---

## 为什么换掉几年前的老 BBR 脚本？

市面上流传多年的老版加速脚本大多停留在 CentOS 7 和 Ubuntu 18.04 时代，在 2026 年的新系统上经常踩坑。下面直接对比核心差异：

| 对比维度 | 传统老旧 BBR 脚本 | `adsorgcn/bbr-script` v2.0 |
|---------|-------------------|----------------------------|
| **BBRv3 支持** | 仅老版 BBRv1 或早已断更的魔改内核包 | 直连 **XanMod 官方源**，自动按 CPU 指令集（`x64v1/v2/v3`）装好 **BBRv3** |
| **TCP 缓冲区大小** | 全场写死固定值，512M 小鸡易爆内存，万兆大水管又跑不满 | 读取物理内存自动分级（`16MB` / `32MB` / `64MB`）并开启 `tcp_mtu_probing` |
| **海外服务器软件源** | 升级内核时无脑把软件源改成国内镜像，海外机器绕地球拉包慢到卡死 | 自动按节点位置分流：海外走官方 CDN 源，国内走阿里云镜像 |
| **新系统兼容性** | 不认 Ubuntu 24.04 DEB822 新源，碰到 Rocky / AlmaLinux 9 直接报错退出 | 原生兼容 **Ubuntu 24.04 `ubuntu.sources`**、ARM64 及 **Rocky / AlmaLinux 8 & 9** |
| **Agent 与脚本集成** | 纯交互死循环，自动化调用必卡住 | 支持 `--auto`、`--bbrv3`、`--status`、`--en` 与免权限 `--json` 输出 |

---

## 系统兼容矩阵

| Linux 发行版 | 支持版本 | 原生 BBR (`fq + bbr`) | XanMod `BBRv3` 内核 |
|--------------|----------|-----------------------|---------------------|
| **Debian** | 10 / 11 / 12 / 13 | 原生秒开 | 支持 (`x86_64` 自动识别 `v1/v2/v3`) |
| **Ubuntu** | 18.04 / 20.04 / 22.04 / 24.04 | 原生秒开 | 支持 (`x86_64` 自动识别 `v1/v2/v3`) |
| **Rocky Linux / AlmaLinux / RHEL** | 8 / 9 | 原生内置直开 | 保持企业级稳定内核 |
| **Oracle Linux / Fedora** | 8 / 9 / 38+ | 原生内置直开 | 保持发行版内核 |
| **CentOS（停服归档）** | 7 / 8 | 自动修复 Vault 源后开启 | 不建议在停服系统更换 |

> **虚拟化说明**：完整支持 KVM、Xen、VMware、Hyper-V 及独立物理机；OpenVZ / LXC 容器共享宿主机内核，不支持在容器内自行更换内核。

---

## 命令行参数一览

| 参数 | 作用说明 | 是否需要 root |
|------|----------|---------------|
| *(无参数)* | 进入可视化交互菜单（若已开启 BBR 会自动展示状态并支持按 `m` 进菜单升 BBRv3） | 是 |
| `-a`, `--auto`, `-y` | 无人值守开启原生 BBR 并写入内存自适应 `/etc/sysctl.d/99-bbr.conf` | 是 |
| `--bbrv3` | 在 Debian / Ubuntu `x86_64` 上无人值守安装官方 XanMod BBRv3 内核 | 是 |
| `-s`, `--status` | 查看当前内核、队列算法（`fq`）、拥塞控制算法与 BBR 代际（`v1/v3`） | 否 |
| `-j`, `--json` | 输出标准 JSON 格式状态，方便自动化运维与 AI Agent 巡检 | 否 |
| `-e`, `--en` | 切换纯英文终端界面 | 视操作而定 |

---

## 常见问题（FAQ）

<details>
<summary><b>1. 原生 BBR（v1）和 XanMod BBRv3 怎么选？</b></summary>

日常建站、轻量代理或 ARM64 机器，直接选菜单 `1`（或 `--auto`）开启 Linux 内核自带的原生 BBR 配合自适应缓冲区，零重启、30 秒生效，稳定性最高。如果是跨太平洋高延迟、晚高峰存在丢包的国际大带宽线路（Debian / Ubuntu `x86_64`），选菜单 `6`（或 `--bbrv3`）装官方 XanMod 内核并重启，高丢包下的吞吐恢复更快。
</details>

<details>
<summary><b>2. 开启 BBR 或重启后怎么验证是否真正生效？</b></summary>

直接运行 `sysctl net.ipv4.tcp_congestion_control net.core.default_qdisc`，返回 `bbr` 和 `fq` 即已生效；如果装了 XanMod 内核，运行 `modinfo tcp_bbr | grep version` 可以看到 `version: 3`，或者直接跑本脚本的 `--status` / `--json` 参数一键查看。
</details>

<details>
<summary><b>3. Rocky Linux 9 / AlmaLinux 9 需要升级内核才能开 BBR 吗？</b></summary>

不需要。Rocky / AlmaLinux 8（`4.18` 内核）与 9（`5.14` 内核）均已原生内置 `tcp_bbr` 模块，直接运行本脚本选 `1` 或 `--auto` 即可加载模块并完成网络栈调优，无需冒险替换第三方内核。
</details>

---

## 新购 VPS 开荒黄金搭档

买完新服务器通常只需跑两步：先验明 IP 真身与回程线路，再开启 BBR 跑满带宽：

* **[adsorgcn/vpscheck](https://github.com/adsorgcn/vpscheck)**：VPS 全能验机脚本，一键检测 **ChatGPT / Claude Code / Cursor / Grok / Netflix** 解锁、IP 住宅纯净度与欺诈分、电信 `CN2 GIA` / 联通 `9929` / 移动 `CMI` 五网回程路由及硬件跑分。
* **[ilang-ai/autocode](https://github.com/ilang-ai/autocode)**：从一句话需求到代码测试与安全部署全自动闭环的开源开发套件。

---

## Star 增长趋势

[![Star History Chart](https://api.star-history.com/svg?repos=adsorgcn/bbr-script&type=Date)](https://star-history.com/#adsorgcn/bbr-script&Date)

## 开源协议

本项目基于 [MIT License](./LICENSE) 开源发布。觉得好用欢迎点一颗 **Star** 收藏备用。
