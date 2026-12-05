# bbr-script · Linux BBR & BBRv3 One-Command Optimizer

<div align="center">

![Version](https://img.shields.io/badge/version-2.0.0-blue.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)
![Platform](https://img.shields.io/badge/platform-Debian%20|%20Ubuntu%20|%20Rocky%20|%20AlmaLinux%20|%20RHEL-orange.svg)

**Native BBR · XanMod BBRv3 Auto-Installer · RAM-Adaptive TCP Stack · Agent-Ready JSON CLI**

[中文文档](./README.md) · English Documentation

</div>

---

## Highlights (v2.0.0)

- **Native BBR & XanMod BBRv3**: Enables native Linux BBR in seconds, or installs the official XanMod `BBRv3` kernel on Debian/Ubuntu `x86_64` with automatic CPU microarchitecture detection (`x64v1 / v2 / v3`).
- **RAM-Adaptive BDP Buffers**: Dynamically scales `rmem_max`, `wmem_max`, `tcp_rmem`, and `tcp_wmem` (`16MB` / `32MB` / `64MB`) based on physical RAM so small instances stay safe while 10Gbps transoceanic links reach full throughput.
- **Geo-Aware Upstream Mirrors**: Keeps official fast CDN repositories on global servers while routing Mainland China nodes to local mirrors automatically, supporting Ubuntu 24.04+ DEB822 `ubuntu.sources` and `arm64`.
- **Unattended & AI-Agent Ready**: Ships `--auto`, `--bbrv3`, `--status`, `--en`, and `--json` flags for Ansible, Cloud-Init, and autonomous DevOps agents.

---

## Quick Start

```bash
# Interactive English menu
bash <(curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh) --en

# Unattended native BBR + adaptive sysctl tuning
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --en --auto

# Unattended XanMod BBRv3 kernel installation (Debian/Ubuntu x86_64)
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | sudo bash -s -- --en --bbrv3

# Machine-readable JSON telemetry (no root required)
curl -sL https://raw.githubusercontent.com/adsorgcn/bbr-script/main/newbbr.sh | bash -s -- --json
```

---

## License

MIT License · [adsorgcn/bbr-script](https://github.com/adsorgcn/bbr-script)
