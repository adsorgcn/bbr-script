# Linux BBR / BBRv3 一键加速脚本 · bbr-script

<div align="center">

![Version](https://img.shields.io/badge/version-2.0.0-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)
![System](https://img.shields.io/badge/system-Debian%20|%20Ubuntu%20|%20Rocky%20|%20AlmaLinux%20|%20CentOS-orange.svg)

**原生 BBR 极速开启 · XanMod BBRv3 一键安装 · 内存自适应 TCP 调优 · 国内外源智能分流**

中文说明 · [English Documentation](./README_EN.md)

</div>

---

## 核心特性（v2.0.0）

- **BBR 与 XanMod BBRv3 双轨支持**：4.9+ 内核秒开原生 BBR；Debian / Ubuntu `x86_64` 支持自动识别 CPU 微架构（`x64v1 / v2 / v3`）一键安装官方 XanMod `BBRv3` 内核。
- **按物理内存自适应 TCP 缓冲区**：自动读取机器内存分级配置 `rmem_max / wmem_max`（`<1GB` 配 `16MB` 防爆内存，`1-4GB` 配 `32MB`，`>=4GB` 配 `64MB` 跑满万兆跨洋带宽），告别一刀切硬编码。
- **国内外节点智能分流**：海外 VPS 保持官方高速 CDN 软件源，绝不强改国内源导致反向减速；国内机器自动匹配阿里云高速镜像，完整兼容 Ubuntu 24.04+ DEB822（`ubuntu.sources`）与 ARM64 `ubuntu-ports`。
- **全面兼容现代企业级 Linux**：原生支持 Rocky Linux 8/9、AlmaLinux 8/9、Oracle Linux 8/9、RHEL 8/9、Fedora 及 Debian 9-13 / Ubuntu 18.04-24.04。
- **自动化与 AI Agent 友好**：新增 `--auto` 无人值守模式、`--bbrv3` 直装模式、`-e` 英文界面以及 `--json` 机器可读状态输出（免 root 可查）。

---

## 快速开始

### 1. 交互式菜单（默认推荐）

```bash
bash <(curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh)
```

英文交互界面：

```bash
bash <(curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh) --en
```

### 2. 无人值守一键开启（适合批量装机 / Cloud-Init / AI Agent）

```bash
# 自动启用原生 BBR + 内存自适应 TCP 栈调优
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --auto

# Debian / Ubuntu x86_64 一键无人值守安装 XanMod BBRv3 内核
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --bbrv3

# 输出 JSON 状态供巡检脚本或 AI Agent 读取（无需 root）
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | bash -s -- --json
```

---

## 系统支持矩阵

| 发行版 | 支持版本 | 原生 BBR | XanMod BBRv3 |
|--------|----------|----------|--------------|
| **Debian** | 10 / 11 / 12 / 13 | 支持 | 支持 (`x86_64`) |
| **Ubuntu** | 18.04 / 20.04 / 22.04 / 24.04 | 支持 | 支持 (`x86_64`) |
| **Rocky / AlmaLinux / RHEL** | 8 / 9 | 原生内置直开 | 使用发行版内核 |
| **CentOS** | 7 / 8 | 自动修复 Vault 源支持 | 不建议在停服系统安装 |

---

## 更新日志

### v2.0.0 (2026-12-05)
- 新增 **XanMod BBRv3** 一键安装选项（自动检测 CPU `x86-64-v1/v2/v3` 指令集层级并预置开机自动启用配置）。
- 新增按机器物理内存自动分级计算 `rmem_max / wmem_max` 与 `tcp_mtu_probing=1` 跨国链路调优。
- 修复海外服务器升级内核时被强制替换为国内阿里云软件源导致下载缓慢的问题，改为按地区自动分流，并兼容 Ubuntu 24.04 DEB822 格式与 ARM64 架构源。
- 修复 Rocky Linux 8/9、AlmaLinux 8/9 被旧逻辑误拦的问题，识别原生内核直接秒开 BBR；移除已失效的阿里云 `elrepo-release-7` 死链。
- 新增 `--auto`、`--bbrv3`、`--status`、`--json`、`--en` 命令行参数，并接入 GitHub Actions 语法门禁与自动发版流水线。

---

## 开源协议

MIT License · [adsorgcn/bbr-script](https://github.com/adsorgcn/bbr-script)
