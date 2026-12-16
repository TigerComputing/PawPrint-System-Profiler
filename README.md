# PawPrint-System-Profiler

A first step to understanding your system's health

Before we begin supporting your systems, we like to get a clear picture of how everything is set up and performing. **PawPrint** is a lightweight system profiling tool that helps us do that.

It gathers key information about your Linux environment so we can:
* Understand the overall health of your systems
* Spot potential risks or misconfigurations early
* Identify anything that might impact support or performance
* Ensure a smooth and informed onboarding process

If you have any questions or would prefer us to assist, just reach out at support@tiger-computing.co.uk

---

## 📦 Overview

**PawPrint** is a Bash-based tool designed to collect essential Linux system information.

---

## 🚀 Usage

Run as root:

```bash
sudo ./pawprint.sh [--debug | --full]
```

### Options

* No option: Compact summary
* `--full`: Detailed, verbose output
* `--debug`: Same as full, but includes function names per line for troubleshooting

> PawPrint will exit if not run on Linux or without root privileges.

---

## ⚙️ Requirements

### Core

* Bash 4 or newer
* Standard Linux utilities:

  * `dmidecode`, `free`, `uptime`, `df`, `lsblk`, `ip`, `ping`, `ss`, `ps`, `systemctl`

### Optional (enhanced checks)

Without these tools the related checks are skipped or show less detail.

* `systemd-detect-virt`
* `ipmitool`
* `lspci`, `nvidia-smi`, `rocm-smi`
* `subscription-manager` / `ua` / `SUSEConnect` / `pvesubscription`
* Storage tools: `vgs`, `zpool`, `ceph`
* Firewall tools: `firewall-cmd`, `ufw`, `iptables`
* Container tools: `docker`, `podman`, `lxc-ls`
* UPS and printing tools: `apcaccess`, `upsc`, `lpstat`

---

## 🔍 What PawPrint Checks

### 🖥️ System Information

* Hostname and OS (including approximate install date and EOL date)
* Kernel version and pending kernel updates
* Subscription status (RHEL, Ubuntu Pro, SLES, Proxmox)
* Cluster and HA software (e.g. Pacemaker, Corosync, DRBD, Kubernetes)
* Virtual vs bare metal detection
* BIOS and hardware details
* CPU, memory, and swap usage
* Memory modules (bare metal only)
* Graphics adapters (discrete, integrated, BMC, and virtual)
* Temperature sensors (bare metal only)
* Time configuration and sync status
* Uptime and system load
* Disk layout and usage (including LVM, RAID, ZFS, Ceph, network mounts)
* UPS status (bare metal only)

---

### 🌐 Networking

* Interface configuration, speed, and error rates
* Routing (default gateway, custom routes, policy routing)
* DNS servers
* Connectivity checks (ping latency over IPv4 and IPv6)
* `/etc/hosts`, `hosts.allow`, and `hosts.deny` configuration review

---

### 📦 Software & Platform

* Hosting panels (e.g. Plesk, cPanel)
* Hypervisors (Proxmox, TrueNAS, QEMU, VirtualBox)
* Available updates and configured package repositories
* Containers (Docker, Podman, LXC)
* UPS monitoring (NUT) and printing (CUPS)

---

### 🔐 Security

* Firewall status (`firewalld`, `ufw`, `iptables`)
* SSH root login configuration
* Sudo access for non-root users
* Members of the `sudo` or `wheel` group

---

### 🧪 Sanity Checks

* Open ports overview (with the owning process in full output)
* Root mail alias configuration
* Process overview (including stuck and zombie processes)
* Running and failed services
* Systemd timers

---

## 🎨 Output Format

Results are colour-coded for clarity:

* 🟢 **Green**: OK / Pass
* 🟡 **Yellow**: Warning / Needs attention
* 🔴 **Red**: Alert / Issue detected
* 🔵 **Blue**: Informational

Set the `NO_COLOR` environment variable to get plain text without colours, for example when saving the report to a file.

---

## 📋 Summary Output (Planned)

Future output improvements will include a concise, copy-paste summary:

```
Info:        Key system snapshot (fastfetch-style)
Problems:    Critical issues identified
Warnings:    Items needing review
Recommendations: Suggested actions (e.g. updates, OS lifecycle)
```

Additional guidance may include:

* External port scan command
* Suggested reboot validation steps

---

## ⚠️ Disclaimer

PawPrint has been thoroughly tested across a wide range of environments and is designed to be safe and non-intrusive. However, as with any publicly available script, we recommend you read it before running it. Running it is at your own risk.

If you have any questions or concerns before running it, please get in touch at **[support@tiger-computing.co.uk](mailto:support@tiger-computing.co.uk)**
