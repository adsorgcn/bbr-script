# Linux BBR & XanMod BBRv3 One-Click Optimizer (`bbr-script`)

<div align="center">

[![GitHub Stars](https://img.shields.io/github/stars/adsorgcn/bbr-script?style=flat-square&logo=github)](https://github.com/adsorgcn/bbr-script/stargazers)
[![Latest Release](https://img.shields.io/github/v/release/adsorgcn/bbr-script?style=flat-square&color=blue)](https://github.com/adsorgcn/bbr-script/releases)
[![CI Status](https://img.shields.io/github/actions/workflow/status/adsorgcn/bbr-script/auto-release.yml?branch=main&style=flat-square&label=CI)](https://github.com/adsorgcn/bbr-script/actions)
[![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)](./LICENSE)

**Enable Native Linux BBR in 10s · One-Click Official XanMod BBRv3 Kernel · RAM-Adaptive TCP Stack · JSON CLI**

**[中文文档](./README.md)** · **English Documentation**

</div>

<p align="center">
  <img src="./assets/terminal-preview.png" alt="bbr-script terminal preview" width="880" />
</p>

---

## Quick Start

```bash
# Interactive English menu
bash <(curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh) --en

# Unattended native BBR + RAM-adaptive TCP sysctl tuning (Ansible / Cloud-Init ready)
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --en --auto

# Unattended official XanMod BBRv3 kernel install on Debian / Ubuntu x86_64
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --en --bbrv3

# Machine-readable JSON telemetry (no root required)
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | bash -s -- --json
```

---

## Why `bbr-script` v2.0 over Legacy Scripts?

| Feature | Legacy `bbr.sh` / `Linux-NetSpeed` | `adsorgcn/bbr-script` v2.0 |
|---------|------------------------------------|----------------------------|
| **BBRv3 Support** | Stuck on BBRv1 or unmaintained custom `.deb` builds | Official **XanMod APT repository** with auto CPU level (`x64v1/v2/v3`) detection |
| **TCP Buffer Sizing** | Hardcoded static values that starve 10Gbps links or OOM 512MB instances | Scales `rmem_max / wmem_max` (`16MB` / `32MB` / `64MB`) dynamically from `/proc/meminfo` |
| **Global Mirror Safety** | Overwrites overseas APT sources with China mirrors | Geo-aware routing keeps fast upstream CDN mirrors outside Mainland China |
| **Modern Distros** | Breaks on Ubuntu 24.04 DEB822 and Rocky / AlmaLinux 9 | Full support for **Ubuntu 24.04 `ubuntu.sources`**, ARM64, and **Rocky / AlmaLinux 8 & 9** |
| **Automation & Agents** | Interactive prompts block automated provisioning | First-class `--auto`, `--bbrv3`, `--status`, `--en`, and `--json` flags |

---

## Companion Toolkits

* **[adsorgcn/vpscheck](https://github.com/adsorgcn/vpscheck)**: All-in-one Linux VPS benchmark, AI coding agent unlock checker (ChatGPT, Claude Code, Cursor, Grok, Gemini), IP purity/rDNS risk scorer, and 5-ISP China return route tracer.
* **[ilang-ai/autocode](https://github.com/ilang-ai/autocode)**: Spec-driven autonomous coding and deployment suite powered by deterministic iLang v5.0 judgment.

---

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=adsorgcn/bbr-script&type=Date)](https://star-history.com/#adsorgcn/bbr-script&Date)

## License

Released under the [MIT License](./LICENSE).
