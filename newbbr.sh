#!/usr/bin/env bash
PATH=/bin:/sbin:/usr/bin:/usr/sbin:/usr/local/bin:/usr/local/sbin:~/bin
export PATH

#=================================================
#  Project: bbr-script (newbbr.sh)
#  System:  Debian 9+, Ubuntu 18.04+, Rocky/Alma/RHEL 8+, CentOS 7+, Fedora, Alpine
#  Feature: Native BBR + XanMod BBRv3 + RAM-Adaptive TCP Tuning + Geo-Aware Mirrors
#  Version: 2.0.0
#  Repo:    https://github.com/adsorgcn/bbr-script
#=================================================

sh_ver="2.0.0"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;36m'
PLAIN='\033[0m'

LANG_MODE="zh"
ACTION_MODE="interactive"

for arg in "$@"; do
    case "$arg" in
        -e|--en|--english) LANG_MODE="en" ;;
        -a|--auto|-y|--yes) ACTION_MODE="auto" ;;
        --bbrv3) ACTION_MODE="bbrv3" ;;
        -s|--status) ACTION_MODE="status" ;;
        -j|--json) ACTION_MODE="json" ;;
        -v|--version) echo "newbbr.sh v${sh_ver}"; exit 0 ;;
        -h|--help)
            cat <<EOF
newbbr.sh v${sh_ver} (https://github.com/adsorgcn/bbr-script)

Usage:
  bash newbbr.sh [options]

Options:
  (no args)       Launch interactive menu
  -a, --auto, -y  Unattended BBR enable + RAM-adaptive TCP tuning
  --bbrv3         Unattended XanMod BBRv3 kernel install (Debian/Ubuntu x86_64)
  -s, --status    Show current BBR, qdisc, and kernel status (no root needed)
  -j, --json      Output machine-readable JSON status for AI Agents (no root needed)
  -e, --en        Use English interface
  -v, --version   Print script version
  -h, --help      Show this help message
EOF
            exit 0
            ;;
    esac
done

msg() {
    if [[ "$LANG_MODE" == "en" ]]; then
        echo -e "$2"
    else
        echo -e "$1"
    fi
}

# Detect OS & Architecture early (safe without root for --status / --json)
OS="unknown"
VER="unknown"
if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    OS="${ID,,}"
    VER="${VERSION_ID%%.*}"
elif [[ -f /etc/redhat-release ]]; then
    OS="centos"
    VER=$(grep -oE '[0-9]+' /etc/redhat-release | head -1)
fi

ARCH=$(uname -m)
case "$ARCH" in
    x86_64)  ARCH_NAME="amd64" ;;
    aarch64) ARCH_NAME="arm64" ;;
    *)       ARCH_NAME="$ARCH" ;;
esac

get_ram_mb() {
    local mem_kb
    mem_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null)
    if [[ -n "$mem_kb" && "$mem_kb" -gt 0 ]]; then
        echo $(( mem_kb / 1024 ))
    else
        echo 1024
    fi
}

calc_max_buf_bytes() {
    local ram_mb
    ram_mb=$(get_ram_mb)
    if [[ "$ram_mb" -lt 1024 ]]; then
        echo 16777216     # 16 MB for <= 1GB RAM VPS
    elif [[ "$ram_mb" -lt 4096 ]]; then
        echo 33554432     # 32 MB for 1-4GB RAM VPS
    else
        echo 67108864     # 64 MB for >= 4GB RAM high-bandwidth VPS
    fi
}

detect_bbr_version() {
    local mod_ver
    if command -v modinfo &>/dev/null; then
        mod_ver=$(modinfo tcp_bbr 2>/dev/null | awk '/^version:/ {print $2}' | head -1)
    fi
    if [[ "$mod_ver" == "3"* ]] || uname -r | grep -qi "xanmod"; then
        echo "v3"
    elif check_bbr_status; then
        echo "v1"
    else
        echo "none"
    fi
}

check_bbr_status() {
    local param
    param=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)
    [[ "$param" == "bbr" || "$param" == "bbr2" || "$param" == "bbr3" ]]
}

check_kernel_native_bbr() {
    local kernel_version major minor
    kernel_version=$(uname -r | cut -d- -f1)
    major=$(echo "$kernel_version" | cut -d. -f1)
    minor=$(echo "$kernel_version" | cut -d. -f2)

    # RHEL/CentOS/Rocky/Alma 8 uses 4.18 with backported tcp_bbr
    if modinfo tcp_bbr &>/dev/null || grep -qw "bbr" /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null; then
        msg "${GREEN}当前内核 $(uname -r) 原生支持 BBR${PLAIN}" \
            "${GREEN}Current kernel $(uname -r) natively supports BBR${PLAIN}"
        return 0
    fi

    if [[ "$major" -gt 5 ]] || [[ "$major" -eq 5 && "$minor" -ge 4 ]]; then
        msg "${GREEN}当前内核 $kernel_version 原生支持 BBR（最佳）${PLAIN}" \
            "${GREEN}Current kernel $kernel_version natively supports BBR (optimal)${PLAIN}"
        return 0
    elif [[ "$major" -eq 4 && "$minor" -ge 9 ]]; then
        msg "${YELLOW}当前内核 $kernel_version 支持 BBR${PLAIN}" \
            "${YELLOW}Current kernel $kernel_version supports BBR${PLAIN}"
        return 0
    else
        msg "${RED}当前内核 $kernel_version 不支持 BBR，需要升级内核${PLAIN}" \
            "${RED}Current kernel $kernel_version does not support BBR; kernel upgrade required${PLAIN}"
        return 1
    fi
}

output_json_status() {
    local bbr_on="false"
    check_bbr_status && bbr_on="true"
    local bbr_ver qdisc cc ram_mb max_buf
    bbr_ver=$(detect_bbr_version)
    qdisc=$(sysctl -n net.core.default_qdisc 2>/dev/null || echo "unknown")
    cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || echo "unknown")
    ram_mb=$(get_ram_mb)
    max_buf=$(sysctl -n net.core.rmem_max 2>/dev/null || echo 0)
    cat <<EOF
{
  "script": "newbbr.sh",
  "version": "${sh_ver}",
  "os": "${OS}",
  "os_version": "${VER}",
  "arch": "${ARCH}",
  "kernel": "$(uname -r)",
  "bbr_enabled": ${bbr_on},
  "bbr_generation": "${bbr_ver}",
  "qdisc": "${qdisc}",
  "congestion_control": "${cc}",
  "ram_mb": ${ram_mb},
  "rmem_max": ${max_buf}
}
EOF
}

show_status() {
    local qdisc cc bbr_ver ram_mb
    qdisc=$(sysctl -n net.core.default_qdisc 2>/dev/null)
    cc=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)
    bbr_ver=$(detect_bbr_version)
    ram_mb=$(get_ram_mb)

    echo -e "\n${BLUE}==================== $( [[ "$LANG_MODE" == "en" ]] && echo "System Status" || echo "系统状态" ) ====================${PLAIN}"
    msg "${GREEN}系统:${PLAIN}     $OS $VER ($ARCH, ${ram_mb}MB RAM)" \
        "${GREEN}OS:${PLAIN}       $OS $VER ($ARCH, ${ram_mb}MB RAM)"
    msg "${GREEN}内核:${PLAIN}     $(uname -r)" \
        "${GREEN}Kernel:${PLAIN}   $(uname -r)"
    if check_bbr_status; then
        msg "${GREEN}BBR状态:${PLAIN}  ✅ 已启用 (${bbr_ver})" \
            "${GREEN}BBR:${PLAIN}      ✅ Enabled (${bbr_ver})"
    else
        msg "${GREEN}BBR状态:${PLAIN}  ❌ 未启用" \
            "${GREEN}BBR:${PLAIN}      ❌ Disabled"
    fi
    msg "${GREEN}队列算法:${PLAIN} ${qdisc:-unknown}" \
        "${GREEN}Qdisc:${PLAIN}    ${qdisc:-unknown}"
    msg "${GREEN}拥塞算法:${PLAIN} ${cc:-unknown}" \
        "${GREEN}CC Algo:${PLAIN}  ${cc:-unknown}"
    echo -e "${BLUE}==================================================${PLAIN}\n"
}

if [[ "$ACTION_MODE" == "json" ]]; then
    output_json_status
    exit 0
elif [[ "$ACTION_MODE" == "status" ]]; then
    show_status
    exit 0
fi

# Root check required for mutating operations
if [[ $EUID -ne 0 ]]; then
    msg "${RED}错误：请使用 root 用户运行此脚本 (sudo bash newbbr.sh)${PLAIN}" \
        "${RED}Error: Please run this script as root (sudo bash newbbr.sh)${PLAIN}"
    exit 1
fi

# Bootstrap curl if missing
if ! command -v curl &>/dev/null; then
    msg "${YELLOW}检测到 curl 未安装，正在自动安装...${PLAIN}" \
        "${YELLOW}curl not found, installing automatically...${PLAIN}"
    if command -v apt-get &>/dev/null; then
        apt-get update -qq && apt-get install -y curl
    elif command -v dnf &>/dev/null; then
        dnf install -y curl
    elif command -v yum &>/dev/null; then
        yum install -y curl
    elif command -v apk &>/dev/null; then
        apk add --no-cache curl
    fi
fi

IS_CN=0
detect_geo() {
    local loc
    loc=$(curl -fsSL --connect-timeout 3 --max-time 4 "https://www.cloudflare.com/cdn-cgi/trace" 2>/dev/null | awk -F= '/^loc=/ {print $2}')
    if [[ "$loc" == "CN" ]]; then
        IS_CN=1
    elif [[ -z "$loc" ]]; then
        # If Cloudflare trace is unreachable, test domestic mirror reachability
        if curl -fsSL --connect-timeout 3 --max-time 4 "https://mirrors.aliyun.com" >/dev/null 2>&1 && \
           ! curl -fsSL --connect-timeout 3 --max-time 4 "https://deb.debian.org" >/dev/null 2>&1; then
            IS_CN=1
        fi
    fi
}

check_dependencies() {
    msg "${BLUE}检查系统依赖...${PLAIN}" "${BLUE}Checking system dependencies...${PLAIN}"
    local pkg_install=""
    if command -v dnf &>/dev/null; then
        pkg_install="dnf install -y"
    elif command -v yum &>/dev/null; then
        pkg_install="yum install -y"
    elif command -v apt-get &>/dev/null; then
        pkg_install="apt-get install -y"
    elif command -v apk &>/dev/null; then
        pkg_install="apk add --no-cache"
    else
        return 0
    fi

    local need_install=()
    for dep in ca-certificates wget curl; do
        local installed=0
        if [[ "$dep" == "ca-certificates" ]]; then
            [[ -f /etc/ssl/certs/ca-certificates.crt || -f /etc/pki/tls/certs/ca-bundle.crt ]] && installed=1
        else
            command -v "$dep" &>/dev/null && installed=1
        fi
        [[ $installed -eq 0 ]] && need_install+=("$dep")
    done

    if [[ ${#need_install[@]} -gt 0 ]]; then
        [[ "$pkg_install" == "apt-get"* ]] && apt-get update -qq
        $pkg_install "${need_install[@]}" >/dev/null 2>&1
        update-ca-certificates 2>/dev/null || update-ca-trust force-enable 2>/dev/null || true
    fi
}

check_virt() {
    local virt_type="unknown"
    if command -v systemd-detect-virt &>/dev/null; then
        virt_type=$(systemd-detect-virt 2>/dev/null || echo "none")
    elif [[ -d /proc/vz && ! -d /proc/bc ]]; then
        virt_type="openvz"
    fi
    msg "${GREEN}虚拟化类型: ${virt_type}${PLAIN}" "${GREEN}Virtualization: ${virt_type}${PLAIN}"
    if [[ "$virt_type" == "openvz" || "$virt_type" == "lxc" ]]; then
        msg "${YELLOW}提示：检测到容器虚拟化 (${virt_type})，内核由宿主机控制，仅可尝试切换已加载算法。${PLAIN}" \
            "${YELLOW}Note: Container virtualization (${virt_type}) detected; kernel upgrades are not supported inside containers.${PLAIN}"
    fi
}

check_boot_space() {
    local boot_available
    boot_available=$(df -Pm /boot 2>/dev/null | tail -1 | awk '{print $4}')
    if [[ -n "$boot_available" && "$boot_available" -lt 120 ]]; then
        msg "${RED}警告：/boot 分区可用空间不足 (${boot_available}MB < 120MB)，建议先执行清理旧内核！${PLAIN}" \
            "${RED}Warning: Low /boot free space (${boot_available}MB < 120MB). Clean old kernels first!${PLAIN}"
        if [[ "$ACTION_MODE" == "interactive" ]]; then
            read -rp "Continue anyway? [y/N]: " continue_boot
            [[ ! "$continue_boot" =~ ^[Yy]$ ]] && return 1
        else
            return 1
        fi
    fi
    return 0
}

check_network() {
    local probes=(
        "https://cloudflare.com/cdn-cgi/trace"
        "https://deb.debian.org"
        "https://mirrors.aliyun.com"
        "https://mirrors.tuna.tsinghua.edu.cn"
    )
    for url in "${probes[@]}"; do
        if curl -fsSL --connect-timeout 4 --max-time 6 "$url" >/dev/null 2>&1; then
            detect_geo
            if [[ $IS_CN -eq 1 ]]; then
                msg "${GREEN}网络环境: 中国大陆节点（自动启用国内镜像加速）${PLAIN}" \
                    "${GREEN}Network: Mainland China detected (using domestic mirrors)${PLAIN}"
            else
                msg "${GREEN}网络环境: 海外/全球节点（保持官方高速 CDN 源）${PLAIN}" \
                    "${GREEN}Network: Global node detected (using official upstream CDN)${PLAIN}"
            fi
            return 0
        fi
    done
    msg "${RED}网络连接检测失败，请检查 DNS 或防火墙设置${PLAIN}" \
        "${RED}Network connectivity check failed; check DNS or firewall${PLAIN}"
    return 1
}

fixCentOSRepo() {
    [[ "$OS" != "centos" ]] && return 0
    [[ "$VER" != "6" && "$VER" != "7" && "$VER" != "8" ]] && return 0
    # Skip CentOS Stream 8/9 if mirrorlist is already migrated, only fix dead mirror.centos.org
    if ! grep -rq "mirror.centos.org\|mirrorlist.centos.org" /etc/yum.repos.d/ 2>/dev/null; then
        return 0
    fi

    msg "${YELLOW}检测到 CentOS ${VER} 官方停服旧源，正在自动修复 Vault 源...${PLAIN}" \
        "${YELLOW}Detected EOL CentOS ${VER} repos, switching to Vault mirrors...${PLAIN}"
    mkdir -p /etc/yum.repos.d/backup
    mv /etc/yum.repos.d/CentOS-*.repo /etc/yum.repos.d/backup/ 2>/dev/null || true

    local vault_host="https://vault.centos.org"
    [[ $IS_CN -eq 1 ]] && vault_host="https://mirrors.aliyun.com/centos-vault"

    if [[ "$VER" == "7" ]]; then
        cat > /etc/yum.repos.d/CentOS-Vault.repo <<EOF
[base]
name=CentOS-7-Vault-Base
baseurl=${vault_host}/7.9.2009/os/\$basearch/
gpgcheck=0
enabled=1
[updates]
name=CentOS-7-Vault-Updates
baseurl=${vault_host}/7.9.2009/updates/\$basearch/
gpgcheck=0
enabled=1
[extras]
name=CentOS-7-Vault-Extras
baseurl=${vault_host}/7.9.2009/extras/\$basearch/
gpgcheck=0
enabled=1
EOF
    elif [[ "$VER" == "8" ]]; then
        cat > /etc/yum.repos.d/CentOS-Vault.repo <<EOF
[baseos]
name=CentOS-8-Vault-BaseOS
baseurl=${vault_host}/8.5.2111/BaseOS/\$basearch/os/
gpgcheck=0
enabled=1
[appstream]
name=CentOS-8-Vault-AppStream
baseurl=${vault_host}/8.5.2111/AppStream/\$basearch/os/
gpgcheck=0
enabled=1
[extras]
name=CentOS-8-Vault-Extras
baseurl=${vault_host}/8.5.2111/extras/\$basearch/os/
gpgcheck=0
enabled=1
EOF
    fi
    yum clean all >/dev/null 2>&1 || true
}

enable_bbr() {
    if ! check_kernel_native_bbr; then
        msg "${YELLOW}当前内核不支持原生 BBR，请先升级内核${PLAIN}" \
            "${YELLOW}Current kernel lacks native BBR; please upgrade kernel first${PLAIN}"
        return 1
    fi

    modprobe tcp_bbr 2>/dev/null || true
    if [[ -d /etc/modules-load.d ]]; then
        echo "tcp_bbr" > /etc/modules-load.d/bbr.conf
    fi

    local max_buf ram_mb
    ram_mb=$(get_ram_mb)
    max_buf=$(calc_max_buf_bytes)

    msg "${BLUE}正在根据内存容量 (${ram_mb}MB) 写入自适应 BBR + fq 调优参数 (缓冲区上限: $((max_buf/1048576))MB)...${PLAIN}" \
        "${BLUE}Applying RAM-adaptive BBR + fq sysctl profile (${ram_mb}MB RAM -> $((max_buf/1048576))MB max TCP buffer)...${PLAIN}"

    mkdir -p /etc/sysctl.d
    if [[ -f /etc/sysctl.d/99-bbr.conf ]]; then
        cp -f /etc/sysctl.d/99-bbr.conf /etc/sysctl.d/99-bbr.conf.bak 2>/dev/null || true
    fi

    cat > /etc/sysctl.d/99-bbr.conf <<EOF
# Managed by newbbr.sh v${sh_ver} (https://github.com/adsorgcn/bbr-script)
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

# RAM-adaptive TCP throughput & cross-border latency tuning (${ram_mb}MB RAM)
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_mtu_probing = 1
net.core.rmem_max = ${max_buf}
net.core.wmem_max = ${max_buf}
net.ipv4.tcp_rmem = 4096 87380 ${max_buf}
net.ipv4.tcp_wmem = 4096 65536 ${max_buf}
net.core.netdev_max_backlog = 16384
net.ipv4.tcp_max_syn_backlog = 8192
EOF

    sysctl --system >/dev/null 2>&1 || sysctl -p /etc/sysctl.d/99-bbr.conf >/dev/null 2>&1

    if check_bbr_status; then
        local bbr_ver
        bbr_ver=$(detect_bbr_version)
        echo -e "${GREEN}╔══════════════════════════════════════════════════╗${PLAIN}"
        msg "${GREEN}║  ✅ BBR (${bbr_ver}) 与自适应网络栈优化已生效！      ║${PLAIN}" \
            "${GREEN}║  ✅ BBR (${bbr_ver}) & Adaptive TCP Tuning Enabled!  ║${PLAIN}"
        echo -e "${GREEN}╚══════════════════════════════════════════════════╝${PLAIN}"
        return 0
    else
        msg "${RED}BBR 启用失败，请检查虚拟化环境（如 OpenVZ）或重启新内核后再试${PLAIN}" \
            "${RED}Failed to enable BBR; check container restrictions or reboot into new kernel${PLAIN}"
        return 1
    fi
}

apply_cn_apt_mirrors_if_needed() {
    # ONLY rewrite apt mirrors when actually inside Mainland China!
    [[ $IS_CN -ne 1 ]] && return 0
    msg "${BLUE}检测到国内网络，正在配置阿里云高速镜像源...${PLAIN}" \
        "${BLUE}Applying domestic Aliyun APT mirror...${PLAIN}"

    if [[ "$OS" == "ubuntu" ]]; then
        local ub_path="ubuntu"
        [[ "$ARCH_NAME" == "arm64" ]] && ub_path="ubuntu-ports"
        if [[ -f /etc/apt/sources.list.d/ubuntu.sources ]]; then
            sed -i "s|http://.*archive.ubuntu.com/ubuntu|https://mirrors.aliyun.com/${ub_path}|g" /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true
            sed -i "s|http://ports.ubuntu.com/ubuntu-ports|https://mirrors.aliyun.com/ubuntu-ports|g" /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true
        elif [[ -f /etc/apt/sources.list ]]; then
            sed -i "s|http://archive.ubuntu.com/ubuntu|https://mirrors.aliyun.com/${ub_path}|g" /etc/apt/sources.list 2>/dev/null || true
            sed -i "s|http://security.ubuntu.com/ubuntu|https://mirrors.aliyun.com/${ub_path}|g" /etc/apt/sources.list 2>/dev/null || true
            sed -i "s|http://ports.ubuntu.com/ubuntu-ports|https://mirrors.aliyun.com/ubuntu-ports|g" /etc/apt/sources.list 2>/dev/null || true
        fi
    elif [[ "$OS" == "debian" ]]; then
        for f in /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources; do
            [[ -f "$f" ]] || continue
            sed -i 's|http://deb.debian.org|https://mirrors.aliyun.com|g; s|https://deb.debian.org|https://mirrors.aliyun.com|g' "$f" 2>/dev/null || true
            sed -i 's|http://security.debian.org|https://mirrors.aliyun.com|g; s|https://security.debian.org|https://mirrors.aliyun.com|g' "$f" 2>/dev/null || true
        done
    fi
}

upgrade_kernel_debian() {
    check_boot_space || return 1
    apply_cn_apt_mirrors_if_needed
    apt-get update
    local dpkg_arch
    dpkg_arch=$(dpkg --print-architecture)

    if [[ "$OS" == "ubuntu" ]]; then
        apt-get install -y linux-generic
    elif [[ "$OS" == "debian" ]]; then
        apt-get install -y "linux-image-${dpkg_arch}"
    fi

    if [[ $? -eq 0 ]]; then
        enable_bbr || true
        msg "${GREEN}✅ 内核升级完成，重启系统 (reboot) 后生效！${PLAIN}" \
            "${GREEN}✅ Kernel upgraded! Reboot system to activate.${PLAIN}"
        return 0
    fi
    return 1
}

detect_x86_uarch_level() {
    local flags
    flags=$(grep -m1 "^flags" /proc/cpuinfo 2>/dev/null || true)
    if echo "$flags" | grep -qw "avx512f" && echo "$flags" | grep -qw "avx512bw" && echo "$flags" | grep -qw "avx512vl"; then
        echo "x64v3"  # Use x64v3 as safe broadly-compatible fast tier even on AVX-512 cloud vCPUs
    elif echo "$flags" | grep -qw "avx2" && echo "$flags" | grep -qw "bmi2" && echo "$flags" | grep -qw "fma"; then
        echo "x64v3"
    elif echo "$flags" | grep -qw "sse4_2" && echo "$flags" | grep -qw "popcnt" && echo "$flags" | grep -qw "ssse3"; then
        echo "x64v2"
    else
        echo "x64v1"
    fi
}

install_xanmod_bbrv3() {
    if [[ ! "$OS" =~ ^(debian|ubuntu)$ ]]; then
        msg "${RED}XanMod BBRv3 自动源目前仅支持 Debian / Ubuntu 系统${PLAIN}" \
            "${RED}XanMod BBRv3 installer currently supports Debian / Ubuntu only${PLAIN}"
        return 1
    fi
    if [[ "$ARCH" != "x86_64" ]]; then
        msg "${RED}XanMod 官方仓库目前仅提供 x86_64 预编译包（当前架构: $ARCH），ARM64 建议使用选项 2 升级最新发行版内核启用原生 BBR${PLAIN}" \
            "${RED}XanMod official APT repo only provides x86_64 packages (current: $ARCH); use Option 2 for ARM64 native BBR${PLAIN}"
        return 1
    fi

    check_boot_space || return 1
    local uarch
    uarch=$(detect_x86_uarch_level)
    msg "${BLUE}检测到 CPU 微架构等级: ${uarch}，正在配置 XanMod 官方源以安装 BBRv3 内核...${PLAIN}" \
        "${BLUE}Detected CPU microarchitecture: ${uarch}; adding official XanMod repo for BBRv3...${PLAIN}"

    apt-get update -qq
    apt-get install -y wget ca-certificates gnupg >/dev/null 2>&1
    mkdir -p /usr/share/keyrings
    wget -qO - https://dl.xanmod.org/archive.key | gpg --dearmor --yes -o /usr/share/keyrings/xanmod-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/xanmod-archive-keyring.gpg] http://deb.xanmod.org releases main" > /etc/apt/sources.list.d/xanmod-release.list

    apt-get update
    if apt-get install -y "linux-xanmod-${uarch}"; then
        # Pre-write 99-bbr.conf so BBRv3 engages automatically on boot
        mkdir -p /etc/sysctl.d
        local max_buf
        max_buf=$(calc_max_buf_bytes)
        cat > /etc/sysctl.d/99-bbr.conf <<EOF
# Managed by newbbr.sh v${sh_ver} - XanMod BBRv3 profile
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_slow_start_after_idle = 0
net.ipv4.tcp_mtu_probing = 1
net.core.rmem_max = ${max_buf}
net.core.wmem_max = ${max_buf}
net.ipv4.tcp_rmem = 4096 87380 ${max_buf}
net.ipv4.tcp_wmem = 4096 65536 ${max_buf}
EOF
        echo -e "${GREEN}╔══════════════════════════════════════════════════════╗${PLAIN}"
        msg "${GREEN}║  ✅ XanMod BBRv3 内核 (linux-xanmod-${uarch}) 安装完成！ ║${PLAIN}" \
            "${GREEN}║  ✅ XanMod BBRv3 (linux-xanmod-${uarch}) Installed!      ║${PLAIN}"
        msg "${GREEN}║  请重启服务器 (reboot)，开机后 BBRv3 将自动生效。    ║${PLAIN}" \
            "${GREEN}║  Please reboot your server to activate BBRv3.        ║${PLAIN}"
        echo -e "${GREEN}╚══════════════════════════════════════════════════════╝${PLAIN}"
        return 0
    else
        msg "${RED}XanMod BBRv3 内核安装失败，请检查上方 apt 输出${PLAIN}" \
            "${RED}XanMod BBRv3 installation failed; check apt output above${PLAIN}"
        return 1
    fi
}

upgrade_kernel_rhel() {
    # Rocky/Alma/RHEL/Oracle/CentOS Stream 8 & 9 already ship native BBR in kernel 4.18+ / 5.14+!
    if [[ -n "$VER" && "$VER" -ge 8 ]] 2>/dev/null; then
        if check_kernel_native_bbr; then
            msg "${GREEN}${OS} ${VER} 当前内核已原生内置 BBR 模块，无需冒险更换第三方内核，正在直接启用...${PLAIN}" \
                "${GREEN}${OS} ${VER} natively includes BBR; enabling directly without third-party kernel swap...${PLAIN}"
            enable_bbr
            return $?
        fi
    fi

    check_boot_space || return 1
    fixCentOSRepo

    if [[ "$VER" == "7" ]]; then
        grep -q "^timeout=" /etc/yum.conf 2>/dev/null || echo "timeout=30" >> /etc/yum.conf
        grep -q "^retries=" /etc/yum.conf 2>/dev/null || echo "retries=3" >> /etc/yum.conf

        rpm --import https://www.elrepo.org/RPM-GPG-KEY-elrepo.org 2>/dev/null || \
        rpm --import https://mirrors.aliyun.com/elrepo/RPM-GPG-KEY-elrepo.org 2>/dev/null || true

        yum install -y https://www.elrepo.org/elrepo-release-7.el7.elrepo.noarch.rpm || {
            msg "${RED}CentOS 7 已于 2024 年底全面停服且 ELRepo el7 归档不可达，强烈建议重装为 Debian 12 或 Rocky Linux 9（自带原生 BBR）。${PLAIN}" \
                "${RED}CentOS 7 is EOL and ELRepo el7 archive is unreachable; please migrate to Debian 12 or Rocky Linux 9.${PLAIN}"
            return 1
        }

        yum clean all
        if yum --enablerepo=elrepo-kernel install -y kernel-ml; then
            grub2-set-default 0
            grub2-mkconfig -o /boot/grub2/grub.cfg
            msg "${GREEN}✅ CentOS 7 内核升级完成，请重启系统后再运行本脚本启用 BBR！${PLAIN}" \
                "${GREEN}✅ CentOS 7 kernel upgraded! Reboot and re-run script to enable BBR.${PLAIN}"
            return 0
        fi
    fi

    msg "${RED}当前系统 (${OS} ${VER}) 暂不支持自动升级内核${PLAIN}" \
        "${RED}Automatic kernel upgrade is not supported on ${OS} ${VER}${PLAIN}"
    return 1
}

remove_old_kernels() {
    if [[ "$OS" =~ ^(centos|rhel|rocky|almalinux|ol|fedora)$ ]]; then
        local pkg_mgr="yum"
        command -v dnf &>/dev/null && pkg_mgr="dnf"
        local installed_kernels kernel_count
        installed_kernels=$(rpm -qa | grep -E '^kernel-(core-|ml-)?[0-9]' | sort -V)
        kernel_count=$(echo "$installed_kernels" | sed '/^$/d' | wc -l)
        if [[ "$kernel_count" -gt 2 ]]; then
            local old_kernels
            old_kernels=$(echo "$installed_kernels" | head -n -2)
            echo -e "${YELLOW}$old_kernels${PLAIN}"
            read -rp "Confirm removing old kernels above? [y/N]: " confirm_remove
            if [[ "$confirm_remove" =~ ^[Yy]$ ]]; then
                echo "$old_kernels" | xargs $pkg_mgr remove -y
                msg "${GREEN}旧内核清理完成${PLAIN}" "${GREEN}Old kernels removed${PLAIN}"
            fi
        else
            msg "${GREEN}无需清理旧内核（当前: $kernel_count 个）${PLAIN}" \
                "${GREEN}No redundant old kernels found (count: $kernel_count)${PLAIN}"
        fi
    elif [[ "$OS" =~ ^(debian|ubuntu)$ ]]; then
        local current_kernel installed_kernels
        current_kernel=$(uname -r)
        installed_kernels=$(dpkg -l | awk '/^ii  linux-image-[0-9]/ {print $2}')
        msg "${YELLOW}当前运行内核: $current_kernel${PLAIN}" "${YELLOW}Running kernel: $current_kernel${PLAIN}"
        echo "$installed_kernels"
        read -rp "Purge non-running kernels? [y/N]: " confirm_remove
        if [[ "$confirm_remove" =~ ^[Yy]$ ]]; then
            for k in $installed_kernels; do
                if [[ "$k" != *"$current_kernel"* ]]; then
                    apt-get purge -y "$k"
                fi
            done
            apt-get autoremove -y
            msg "${GREEN}旧内核清理完成${PLAIN}" "${GREEN}Old kernels purged${PLAIN}"
        fi
    fi
}

show_menu() {
    clear
    echo -e "${BLUE}╔══════════════════════════════════════════════════════╗${PLAIN}"
    if [[ "$LANG_MODE" == "en" ]]; then
        echo -e "${BLUE}║       Linux BBR & BBRv3 Optimizer v${sh_ver}             ║${PLAIN}"
        echo -e "${BLUE}║       Adaptive TCP Stack · Geo-Aware Mirrors         ║${PLAIN}"
        echo -e "${BLUE}║       https://github.com/adsorgcn/bbr-script         ║${PLAIN}"
    else
        echo -e "${BLUE}║       Linux BBR / BBRv3 一键加速脚本 v${sh_ver}          ║${PLAIN}"
        echo -e "${BLUE}║       内存自适应调优 · 国内外智能分流 · 原生兼容     ║${PLAIN}"
        echo -e "${BLUE}║       开源主页: github.com/adsorgcn/bbr-script       ║${PLAIN}"
    fi
    echo -e "${BLUE}╚══════════════════════════════════════════════════════╝${PLAIN}"
    show_status
    if [[ "$LANG_MODE" == "en" ]]; then
        echo -e "${GREEN}1.${PLAIN} Enable BBR + Adaptive TCP Tuning ${YELLOW}(Recommended)${PLAIN}"
        echo -e "${GREEN}2.${PLAIN} Upgrade Distro Kernel (Debian / Ubuntu)"
        echo -e "${GREEN}3.${PLAIN} Enable BBR / Upgrade Kernel (Rocky / Alma / RHEL / CentOS)"
        echo -e "${GREEN}4.${PLAIN} Clean Old Kernels (Free /boot space)"
        echo -e "${GREEN}5.${PLAIN} Show Detailed Status"
        echo -e "${GREEN}6.${PLAIN} Install XanMod BBRv3 Kernel ${YELLOW}(Debian / Ubuntu x86_64)${PLAIN}"
        echo " ----------------------------------------"
        echo -e "${GREEN}0.${PLAIN} Exit"
        echo ""
        read -rp "Select an option [0-6]: " choice
    else
        echo -e "${GREEN}1.${PLAIN} 启用 BBR + 内存自适应 TCP 调优 ${YELLOW}(推荐首选)${PLAIN}"
        echo -e "${GREEN}2.${PLAIN} 升级系统内核（Ubuntu / Debian）"
        echo -e "${GREEN}3.${PLAIN} 启用或升级内核（Rocky / Alma / RHEL / CentOS）"
        echo -e "${GREEN}4.${PLAIN} 清理多余旧内核 ${YELLOW}(释放 /boot 空间)${PLAIN}"
        echo -e "${GREEN}5.${PLAIN} 查看当前详细状态"
        echo -e "${GREEN}6.${PLAIN} 一键安装 XanMod BBRv3 内核 ${YELLOW}(Debian / Ubuntu x86_64)${PLAIN}"
        echo " ----------------------------------------"
        echo -e "${GREEN}0.${PLAIN} 退出"
        echo ""
        read -rp "请选择操作 [0-6]: " choice
    fi

    case "$choice" in
        1) enable_bbr ;;
        2)
            if [[ "$OS" =~ ^(debian|ubuntu)$ ]]; then
                upgrade_kernel_debian
                read -rp "Reboot now? [y/N]: " reboot_now
                [[ "$reboot_now" =~ ^[Yy]$ ]] && reboot
            else
                msg "${RED}此选项仅适用于 Debian / Ubuntu${PLAIN}" "${RED}Debian / Ubuntu only${PLAIN}"
            fi
            ;;
        3)
            if [[ "$OS" =~ ^(centos|rhel|rocky|almalinux|ol|fedora)$ ]]; then
                upgrade_kernel_rhel
            else
                msg "${RED}此选项仅适用于 RHEL / Rocky / AlmaLinux / CentOS 系列${PLAIN}" "${RED}RHEL / Rocky / AlmaLinux / CentOS family only${PLAIN}"
            fi
            ;;
        4) remove_old_kernels ;;
        5) show_status ;;
        6)
            install_xanmod_bbrv3
            if [[ $? -eq 0 ]]; then
                read -rp "Reboot now to activate BBRv3? [y/N]: " reboot_now
                [[ "$reboot_now" =~ ^[Yy]$ ]] && reboot
            fi
            ;;
        0) exit 0 ;;
        *) msg "${RED}无效选项，请输入 0 到 6${PLAIN}" "${RED}Invalid option; choose 0 to 6${PLAIN}" ;;
    esac

    echo ""
    read -rp "Press Enter to return to menu..." _
    show_menu
}

# Pre-flight
check_dependencies
check_network
check_virt
fixCentOSRepo

if [[ "$ACTION_MODE" == "auto" ]]; then
    enable_bbr
    exit $?
elif [[ "$ACTION_MODE" == "bbrv3" ]]; then
    install_xanmod_bbrv3
    exit $?
fi

# Interactive mode: if BBR is already enabled, show status and offer optional BBRv3 or tuning refresh
if check_bbr_status && check_kernel_native_bbr >/dev/null 2>&1; then
    show_status
    msg "${GREEN}检测到当前已开启 BBR。按 m 进入完整菜单（可升级 BBRv3 或刷新自适应参数），按其他任意键直接退出...${PLAIN}" \
        "${GREEN}BBR is already active. Press 'm' for full menu (e.g. install BBRv3), or any other key to exit...${PLAIN}"
    read -n1 -rp "" key
    echo ""
    if [[ "$key" =~ ^[Mm]$ ]]; then
        show_menu
    fi
    exit 0
fi

show_menu
