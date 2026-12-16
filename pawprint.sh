#!/bin/bash
# System Profiler (PawPrint)
# Comprehensive system information tool
# Tiger Computing LTD
# https://github.com/tiger-computing/pawprint

set -u

#──────────────────────────────
# SCRIPT RELATED CONFIGURATION
#──────────────────────────────

# Version shown in the banner, so a report can be matched to a release outside the repo
PAWPRINT_VERSION="0.9"

# Colors
if [ -n "${NO_COLOR:-}" ]; then
  RED=''
  GREEN=''
  YELLOW=''
  BLUE=''
  NC=''
else
  RED=$'\033[0;31m'
  GREEN=$'\033[0;32m'
  YELLOW=$'\033[1;33m'
  BLUE=$'\033[0;34m'
  NC=$'\033[0m' # No Color
fi

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "${RED}This script must be run as root.${NC}"
    exit 1
fi

# Check if system is Linux
if [ "$(uname -s)" != "Linux" ]; then
    echo "${RED}$(uname -s) systems are not supported.${NC}"
    exit 1
fi

# Check for --debug or --full flag
DEBUG=false
FULL=false
if [ "${1:-}" = "--debug" ]; then
    DEBUG=true
    FULL=true  # automatically enable FULL as well
elif [ "${1:-}" = "--full" ]; then
    FULL=true
fi

# Spinner frames from loading.sh
frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')

# Initial message; the version is set into the bottom border of the box
banner_tag=" v${PAWPRINT_VERSION} "
printf -v banner_rule '%*s' $(( 40 - ${#banner_tag} )) ''
echo "${BLUE}┌─────────────────────────────────────────┐"
echo "│       PawPrint System Profiler          │"
echo "│         Tiger Computing LTD             │"
echo "│ https://tiger-computing.co.uk/pawprint/ │"
echo "└${banner_rule// /─}${banner_tag}─┘${NC}"
echo

# End-of-life dates, keyed by "ID VERSION_ID" as found in /etc/os-release. A key holding
# only the major version covers all of its minor releases (rhel 9 -> 9.0 ... 9.x).
# Source: endoflife.date, last updated November 2026.
declare -A DISTRO_EOL
# Ubuntu LTS: end of standard support (ESM/Ubuntu Pro adds five years)
DISTRO_EOL["ubuntu 12.04"]="April 2017"
DISTRO_EOL["ubuntu 14.04"]="April 2019"
DISTRO_EOL["ubuntu 16.04"]="April 2021"
DISTRO_EOL["ubuntu 18.04"]="May 2023"
DISTRO_EOL["ubuntu 20.04"]="May 2025"
DISTRO_EOL["ubuntu 22.04"]="June 2027"
DISTRO_EOL["ubuntu 24.04"]="May 2029"
DISTRO_EOL["ubuntu 26.04"]="May 2031"
# Ubuntu interim releases
DISTRO_EOL["ubuntu 24.10"]="July 2025"
DISTRO_EOL["ubuntu 25.04"]="January 2026"
DISTRO_EOL["ubuntu 25.10"]="July 2026"
DISTRO_EOL["ubuntu 26.10"]="July 2027"
# Debian: end of LTS
DISTRO_EOL["debian 7"]="May 2018"
DISTRO_EOL["debian 8"]="June 2020"
DISTRO_EOL["debian 9"]="June 2022"
DISTRO_EOL["debian 10"]="June 2024"
DISTRO_EOL["debian 11"]="August 2026"
DISTRO_EOL["debian 12"]="June 2028"
DISTRO_EOL["debian 13"]="June 2030"
# Red Hat Enterprise Linux: end of maintenance support
DISTRO_EOL["rhel 5"]="March 2017"
DISTRO_EOL["rhel 6"]="November 2020"
DISTRO_EOL["rhel 7"]="June 2024"
DISTRO_EOL["rhel 8"]="May 2029"
DISTRO_EOL["rhel 9"]="May 2032"
DISTRO_EOL["rhel 10"]="May 2035"
# CentOS Linux
DISTRO_EOL["centos 5"]="March 2017"
DISTRO_EOL["centos 6"]="November 2020"
DISTRO_EOL["centos 7"]="June 2024"
DISTRO_EOL["centos 8"]="December 2021"
# CentOS Stream
DISTRO_EOL["centos-stream 8"]="May 2024"
DISTRO_EOL["centos-stream 9"]="May 2027"
DISTRO_EOL["centos-stream 10"]="May 2030"
# Rocky Linux
DISTRO_EOL["rocky 8"]="May 2029"
DISTRO_EOL["rocky 9"]="May 2032"
DISTRO_EOL["rocky 10"]="May 2035"
# AlmaLinux
DISTRO_EOL["almalinux 8"]="May 2029"
DISTRO_EOL["almalinux 9"]="May 2032"
DISTRO_EOL["almalinux 10"]="May 2035"
# Oracle Linux: end of premier support
DISTRO_EOL["ol 6"]="March 2021"
DISTRO_EOL["ol 7"]="December 2024"
DISTRO_EOL["ol 8"]="July 2029"
DISTRO_EOL["ol 9"]="June 2032"
DISTRO_EOL["ol 10"]="June 2035"
# SUSE Linux Enterprise Server: end of general support, per service pack
DISTRO_EOL["sles 11.4"]="March 2019"
DISTRO_EOL["sles 12"]="June 2016"
DISTRO_EOL["sles 12.1"]="May 2017"
DISTRO_EOL["sles 12.2"]="March 2018"
DISTRO_EOL["sles 12.3"]="June 2019"
DISTRO_EOL["sles 12.4"]="June 2020"
DISTRO_EOL["sles 12.5"]="October 2024"
DISTRO_EOL["sles 15"]="December 2019"
DISTRO_EOL["sles 15.1"]="January 2021"
DISTRO_EOL["sles 15.2"]="December 2021"
DISTRO_EOL["sles 15.3"]="December 2022"
DISTRO_EOL["sles 15.4"]="December 2023"
DISTRO_EOL["sles 15.5"]="December 2024"
DISTRO_EOL["sles 15.6"]="December 2025"
DISTRO_EOL["sles 15.7"]="July 2031"
DISTRO_EOL["sles 16"]="November 2027"
DISTRO_EOL["sles 16.1"]="November 2028"
# openSUSE Leap
DISTRO_EOL["opensuse-leap 15.5"]="December 2024"
DISTRO_EOL["opensuse-leap 15.6"]="April 2026"
DISTRO_EOL["opensuse-leap 16"]="October 2027"
# Fedora
DISTRO_EOL["fedora 35"]="December 2022"
DISTRO_EOL["fedora 36"]="May 2023"
DISTRO_EOL["fedora 37"]="December 2023"
DISTRO_EOL["fedora 38"]="May 2024"
DISTRO_EOL["fedora 39"]="November 2024"
DISTRO_EOL["fedora 40"]="May 2025"
DISTRO_EOL["fedora 41"]="December 2025"
DISTRO_EOL["fedora 42"]="May 2026"
DISTRO_EOL["fedora 43"]="December 2026"
DISTRO_EOL["fedora 44"]="June 2027"
DISTRO_EOL["fedora 45"]="December 2027"
# Amazon Linux
DISTRO_EOL["amzn 2"]="June 2026"
DISTRO_EOL["amzn 2023"]="June 2029"

# Global error counter and message arrays
CHECK_ERRORS=0
CHECK_WARNINGS=0
declare -a ERROR_MESSAGES
declare -a WARNING_MESSAGES

# Enhanced run_check function that works with bash functions
run_check() {
    local description=$1
    local check_func=$2
    local i=0 status=0
    local temp_output
    temp_output=$(mktemp)

    if [ "$DEBUG" = true ]; then
        # Run the check synchronously with no spinner
        (
            [ -n "${TRACE:-}" ] && set -x
            $check_func
        ) > "$temp_output" || status=$?
    else
        # Run the check function in background with error capture
        (
            [ -n "${TRACE:-}" ] && set -x
            $check_func
        ) > "$temp_output" &
        pid=$!

        # Show spinner while check runs
        while kill -0 $pid 2>/dev/null; do
            printf "\r${YELLOW}${frames[i]}${NC} %s..." "$description"
            (( i = (i + 1) % ${#frames[@]} ))
            sleep 0.1
        done

        wait $pid || status=$?
    fi

    if [ "$status" -ne 0 ]; then
        # Check failed - capture error
        (( CHECK_ERRORS++ ))
        ERROR_MESSAGES+=("$description failed (exit code: $status)")
        echo "${RED}ERROR: $description failed (exit code: $status)${NC}" >> "$temp_output"
    fi

    # Clear the spinner line and show result
    printf "\r\033[K"

    # Check for empty output: if check succeeded (status=0) with no output, silently skip
    # If check failed (status!=0) with no output, show warning
    if [ ! -s "$temp_output" ]; then
        if [ "$status" -eq 0 ]; then
            # Successful check with no output = silent skip (don't show anything)
            rm -f "$temp_output"
            return 0
        else
            # Failed check with no output = warning
            (( CHECK_WARNINGS++ ))
            WARNING_MESSAGES+=("$description produced no output")
            echo "${YELLOW}WARNING: $description produced no output${NC}" > "$temp_output"
        fi
    fi

    # Output the check result with debug mode column if enabled
    if [ "$DEBUG" = true ]; then
        while IFS= read -r line; do
            [ -n "$line" ] && printf "%-20s | %s\n" "$check_func" "$line"
        done < "$temp_output"
    else
        cat "$temp_output"
    fi

    # Cleanup temp files
    rm -f "$temp_output"
}

#─────────────
# SYSTEM INFO
#─────────────

# Check hostname and FQDN, validate hostname format
check_hostname() {
    local host fqdn
    host=$(hostname 2>/dev/null || echo "Unknown")
    fqdn=$(hostname -f 2>/dev/null || echo "Unknown")
    if [[ "$host" =~ ^[.a-z0-9-]+$ ]]; then
        echo "Hostname: ${GREEN}$host${NC} (${BLUE}$fqdn${NC})"
    else
        echo "Hostname: ${RED}$host${NC} (${BLUE}$fqdn${NC})"
    fi
}

# Check if system is a VM or bare metal, best effort to identify provider if VM
# Display ipmi info if bare metal
check_systype() {
    if systemd-detect-virt >/dev/null 2>&1 && [[ $(systemd-detect-virt) != none ]]; then
        virt=$(systemd-detect-virt)

        # Try to determine cloud provider
        if [[ -f /sys/class/dmi/id/product_name ]]; then
            read -r name < /sys/class/dmi/id/product_name

            case $name in
                *Amazon*)     provider="AWS" ;;
                *Google*)     provider="GCP" ;;
                *Azure*|*microsoft*) provider="Azure" ;;
                *Linode*)     provider="Linode" ;;
                *DigitalOcean*) provider="DigitalOcean" ;;
                *)            provider="" ;;
            esac
        fi

        # Fallback - additional hints
        [[ -z $provider && -f /sys/class/dmi/id/sys_vendor ]] &&
            read -r vendor < /sys/class/dmi/id/sys_vendor &&
            [[ $vendor == *Hetzner* ]] && provider="Hetzner"

        output="Type: VM (${BLUE}$virt${NC})"
        [[ $provider ]] && output+="  likely ${BLUE}$provider${NC}"
    else
        local ipmi=""
        if command -v ipmitool >/dev/null; then
            ipmi=$(ipmitool -I open mc info 2>/dev/null | awk '/Firmware Revision/ {print "IPMI: " $NF}')
        fi
        output="Type: ${YELLOW}Bare Metal${NC}${ipmi:+  (${BLUE}$ipmi${NC})}"
    fi

    echo "$output"
}

# Retrieve BIOS details from dmidecode
check_bios() {
    local manufacturer product version serial
    local output=""
    manufacturer=$(dmidecode -s system-manufacturer 2>/dev/null || echo "Unknown")
    product=$(dmidecode -s system-product-name 2>/dev/null || echo "Unknown")
    version=$(dmidecode -s system-version 2>/dev/null || echo "Unknown")
    serial=$(dmidecode -s system-serial-number 2>/dev/null || echo "Unknown")
    [ "$manufacturer" != "Unknown" ] && output="${NC}Manufacturer: ${BLUE}$manufacturer${NC} | ${NC}Product: ${BLUE}$product${NC} | ${NC}Version: ${BLUE}$version${NC} | ${NC}Serial: ${BLUE}$serial${NC}"
    if [ -n "$output" ]; then
        echo "$output"
    else
        echo "${YELLOW}BIOS: No data available${NC}"
    fi
}

# Display CPU details
check_cpu() {
    local chips model cores
    chips=$(grep "physical id" /proc/cpuinfo 2>/dev/null | sort -u | wc -l || echo "Unknown")
    model=$(grep "model name" /proc/cpuinfo 2>/dev/null | head -1 | cut -d':' -f2 | sed 's/^\s*//' || echo "Unknown")
    cores=$(nproc 2>/dev/null || echo "Unknown")
    if [ "$chips" != "Unknown" ] && [ "$model" != "Unknown" ] && [ "$cores" != "Unknown" ]; then
        echo "Processor: $chips CPU(s), Model: ${BLUE}$model${NC}, $cores Cores/Threads"
    else
        echo "${YELLOW}Processor: No data available${NC}"
    fi
}

# Memory and swap usage
check_memory() {
    local total used swap_total swap_used mem_percent
    local swap_percent=0
    total=$(free -h 2>/dev/null | awk '/^Mem:/ {print $2}' || echo "Unknown")
    used=$(free -h 2>/dev/null | awk '/^Mem:/ {print $3}' || echo "Unknown")
    swap_total=$(free -h 2>/dev/null | awk '/^Swap:/ {print $2}' || echo "Unknown")
    swap_used=$(free -h 2>/dev/null | awk '/^Swap:/ {print $3}' || echo "Unknown")
    mem_percent=$(free 2>/dev/null | awk '/^Mem:/ {print ($3/$2)*100}' | awk '{printf "%.0f", $1}' || echo "N/A")
    if [ "$swap_total" != "0B" ] && [ "$swap_total" != "Unknown" ]; then
        swap_percent=$(free 2>/dev/null | awk '/^Swap:/ {print ($3/$2)*100}' | awk '{printf "%.0f", $1}' || echo "N/A")
    fi
    if [ "$total" = "Unknown" ] || [ "$used" = "Unknown" ]; then
        echo "${YELLOW}Memory: No data available${NC}"
        return
    fi
    local mem_color=""
    if [ "$mem_percent" != "N/A" ] && [ "$mem_percent" -lt 70 ]; then
        mem_color="${GREEN}"
    elif [ "$mem_percent" != "N/A" ] && [ "$mem_percent" -ge 71 ] && [ "$mem_percent" -le 88 ]; then
        mem_color="${YELLOW}"
    else
        mem_color="${RED}"
    fi
    if [ "$swap_total" != "0B" ] && [ "$swap_total" != "Unknown" ]; then
        if [ "$swap_percent" != "N/A" ] && [ "$swap_percent" -gt 30 ]; then
            echo "Memory: ${BLUE}Total RAM: $total ${mem_color}(Used: $used), Swap: $swap_total (Used: $swap_used)${RED} (Swap usage: ${swap_percent}%)${NC}"
        else
            echo "Memory: ${BLUE}Total RAM: $total ${mem_color}(Used: $used), Swap: $swap_total (Used: $swap_used)${GREEN} (Swap usage: ${swap_percent}%)${NC}"
        fi
    else
        echo "Memory: ${BLUE}Total RAM: $total ${mem_color}(Used: $used), ${RED}No Swap${NC}"
    fi
}

# Installed memory modules from DMI, bare metal only: one summary line, plus what is
# needed to order a matching or replacement module in debug/full mode
check_dimms() {
    local detail=false
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then detail=true; fi

    # Virtual machines and containers only see virtual modules: stay silent
    if command -v systemd-detect-virt >/dev/null 2>&1; then
        if systemd-detect-virt >/dev/null 2>&1 && [[ $(systemd-detect-virt 2>/dev/null) != none ]]; then
            return 0
        fi
    elif grep -q '^flags.*[[:space:]]hypervisor' /proc/cpuinfo 2>/dev/null; then
        return 0
    fi

    if ! command -v dmidecode >/dev/null 2>&1; then
        [ "$DEBUG" = true ] && echo "Memory Modules: ${BLUE}N/A (dmidecode not installed)${NC}"
        return 0
    fi

    # "32 GB" / "16384 MB" -> megabytes in DM_MB (empty when it is not a size)
    _dm_mb() {
        local re='^([0-9]+) ?([kKMGT])i?B$'
        DM_MB=""
        [[ ${1:-} =~ $re ]] || return 0
        case "${BASH_REMATCH[2]}" in
            k|K) DM_MB=$(( BASH_REMATCH[1] / 1024 )) ;;
            M) DM_MB=$(( BASH_REMATCH[1] )) ;;
            G) DM_MB=$(( BASH_REMATCH[1] * 1024 )) ;;
            T) DM_MB=$(( BASH_REMATCH[1] * 1048576 )) ;;
        esac
    }

    # Megabytes -> 16GB / 512MB / 2TB in DM_S
    _dm_size() {
        if [ "$1" -ge 1048576 ] && [ $(( $1 % 1048576 )) -eq 0 ]; then
            DM_S="$(( $1 / 1048576 ))TB"
        elif [ "$1" -ge 1024 ] && [ $(( $1 % 1024 )) -eq 0 ]; then
            DM_S="$(( $1 / 1024 ))GB"
        else
            DM_S="${1}MB"
        fi
    }

    # Firmware placeholder strings -> "-"; result in DM_V
    _dm_clean() {
        local re='^(0x)?(0+|[Ff]+)$'
        DM_V=${1:-}
        case "$DM_V" in
            ""|Unknown|Other|None|Undefined|"Not Specified"|"Not Provided"|"Not Available"|"N/A"|"NO DIMM"|"No DIMM"|"[Empty]"|"To Be Filled By O.E.M."|"<OUT OF SPEC>"|"<BAD INDEX>") DM_V="-" ;;
        esac
        [[ $DM_V =~ $re ]] && DM_V="-"
        return 0
    }

    # Some firmware reports the JEDEC ID instead of the manufacturer's name; result in DM_V
    _dm_vendor() {
        local v re='^[0-9A-F]{4,}$'
        _dm_clean "${1:-}"
        v=${DM_V#0x}; v=${v^^}
        [[ $v =~ $re ]] || return 0
        case "${v:0:4}" in
            80CE|00CE) DM_V="Samsung" ;;
            80AD|00AD) DM_V="SK Hynix" ;;
            802C|002C) DM_V="Micron" ;;
            0198) DM_V="Kingston" ;;
            859B) DM_V="Crucial" ;;
            830B) DM_V="Nanya" ;;
        esac
    }

    # Parse DMI type 16 (memory arrays) and type 17 (one entry per slot)
    local -a A_handle=() A_use=() A_ecc=() A_max=()
    local -a S_arr=() S_loc=() S_size=() S_form=() S_type=() S_detail=() S_speed=() S_cspeed=()
    local -a S_vendor=() S_part=() S_serial=() S_rank=() S_volt=() S_tw=() S_dw=()
    local n_a=0 n_s=0 cur="" idx=0 line key val
    local re_handle='^Handle (0x[0-9A-Fa-f]+), DMI type ([0-9]+)'
    while read -r line; do
        if [[ $line =~ $re_handle ]]; then
            case "${BASH_REMATCH[2]}" in
                16) cur=a; idx=$n_a; n_a=$((n_a + 1))
                    A_handle[idx]=${BASH_REMATCH[1]}; A_use[idx]=""; A_ecc[idx]=""; A_max[idx]="" ;;
                17) cur=s; idx=$n_s; n_s=$((n_s + 1))
                    S_arr[idx]=""; S_loc[idx]=""; S_size[idx]=""; S_form[idx]=""; S_type[idx]=""
                    S_detail[idx]=""; S_speed[idx]=""; S_cspeed[idx]=""; S_vendor[idx]=""; S_part[idx]=""
                    S_serial[idx]=""; S_rank[idx]=""; S_volt[idx]=""; S_tw[idx]=""; S_dw[idx]="" ;;
                *) cur="" ;;
            esac
            continue
        fi
        [ -n "$cur" ] && [[ $line == *:* ]] || continue
        key=${line%%:*}; val=${line#*:}; val=${val# }
        case "$cur:$key" in
            "a:Use") A_use[idx]=$val ;;
            "a:Error Correction Type") A_ecc[idx]=$val ;;
            "a:Maximum Capacity") A_max[idx]=$val ;;
            "s:Array Handle") S_arr[idx]=$val ;;
            "s:Locator") S_loc[idx]=$val ;;
            "s:Size") S_size[idx]=$val ;;
            "s:Form Factor") S_form[idx]=$val ;;
            "s:Type") S_type[idx]=$val ;;
            "s:Type Detail") S_detail[idx]=$val ;;
            "s:Speed") S_speed[idx]=$val ;;
            "s:Configured Memory Speed"|"s:Configured Clock Speed") S_cspeed[idx]=$val ;;
            "s:Manufacturer") S_vendor[idx]=$val ;;
            "s:Part Number") S_part[idx]=$val ;;
            "s:Serial Number") S_serial[idx]=$val ;;
            "s:Rank") S_rank[idx]=$val ;;
            "s:Configured Voltage") S_volt[idx]=$val ;;
            "s:Total Width") S_tw[idx]=${val% bits} ;;
            "s:Data Width") S_dw[idx]=${val% bits} ;;
        esac
    done < <(dmidecode -t 16 -t 17 2>/dev/null)

    # Table rows for populated slots, summary groups, list of empty slots
    local -a R_slot=() R_size=() R_type=() R_form=() R_ecc=() R_rank=() R_volt=() R_vendor=() R_part=() R_serial=() R_note=()
    local -a G_key=() G_count=()
    local n_r=0 n_g=0 slots=0 max_mb=0 empty="" i j a use
    local size type form ecc speed cspeed group
    local re_speed='^([0-9]+) ?(MT/s|MHz)' re_num='^[0-9]+$'

    for ((a = 0; a < n_a; a++)); do
        [ -z "${A_use[a]}" ] || [ "${A_use[a]}" = "System Memory" ] || continue
        _dm_mb "${A_max[a]}"
        [ -n "$DM_MB" ] && max_mb=$((max_mb + DM_MB))
    done

    for ((i = 0; i < n_s; i++)); do
        # Which array the slot belongs to: skip flash/ROM sockets, pick up the ECC mode
        use=""; ecc=""
        for ((a = 0; a < n_a; a++)); do
            [ "${A_handle[a]}" = "${S_arr[i]}" ] || continue
            use=${A_use[a]}
            case "${A_ecc[a]}" in
                *ECC*|*CRC*) ecc="ECC" ;;
                None) ecc="non-ECC" ;;
            esac
            break
        done
        [ -z "$use" ] || [ "$use" = "System Memory" ] || continue
        case "${S_type[i]}" in Flash|ROM|EPROM|EEPROM|FEPROM) continue ;; esac

        slots=$((slots + 1))
        _dm_clean "${S_loc[i]}"
        [ "$DM_V" = "-" ] && DM_V="slot $slots"
        _dm_mb "${S_size[i]}"
        if [ -z "$DM_MB" ] || [ "$DM_MB" -eq 0 ]; then
            empty+="${empty:+, }$DM_V"
            continue
        fi
        R_slot[n_r]=$DM_V
        _dm_size "$DM_MB"; size=$DM_S

        # DDR4-3200: technology plus rated speed
        _dm_clean "${S_type[i]}"; type=$DM_V
        [ "$type" = "RAM" ] && type="-"
        speed=""; cspeed=""
        [[ ${S_speed[i]} =~ $re_speed ]] && speed=${BASH_REMATCH[1]}
        [[ ${S_cspeed[i]} =~ $re_speed ]] && cspeed=${BASH_REMATCH[1]}
        if [ "$type" != "-" ] && [ -n "$speed" ]; then
            type="${type}-${speed}"
        elif [ -n "$speed" ]; then
            type="${speed}MT/s"
        fi

        # Registered, load-reduced and unbuffered modules are not interchangeable
        _dm_clean "${S_form[i]}"; form=$DM_V
        if [ "$form" = "DIMM" ]; then
            case "${S_detail[i]}" in
                *LRDIMM*) form="LRDIMM" ;;
                *Unbuffered*) form="UDIMM" ;;
                *Registered*) form="RDIMM" ;;
            esac
        fi

        # A module wider than its data path carries check bits
        if [[ ${S_tw[i]} =~ $re_num && ${S_dw[i]} =~ $re_num ]]; then
            if [ "${S_tw[i]}" -gt "${S_dw[i]}" ]; then
                ecc="ECC"
            elif [ -z "$ecc" ]; then
                ecc="non-ECC"
            fi
        fi

        R_size[n_r]=$size; R_type[n_r]=$type; R_form[n_r]=$form
        case "$ecc" in ECC) R_ecc[n_r]="yes" ;; non-ECC) R_ecc[n_r]="no" ;; *) R_ecc[n_r]="-" ;; esac
        _dm_clean "${S_rank[i]}"; R_rank[n_r]=$DM_V
        _dm_clean "${S_volt[i]}"; R_volt[n_r]=${DM_V// /}
        _dm_vendor "${S_vendor[i]}"; R_vendor[n_r]=$DM_V
        _dm_clean "${S_part[i]}"; R_part[n_r]=$DM_V
        _dm_clean "${S_serial[i]}"; R_serial[n_r]=$DM_V
        R_note[n_r]=""
        if [ -n "$speed" ] && [ -n "$cspeed" ] && [ "$cspeed" -lt "$speed" ]; then
            R_note[n_r]="running at ${cspeed}"
        fi
        n_r=$((n_r + 1))

        # Identical modules are counted together: "2 x 16GB DDR4-3200 SODIMM non-ECC"
        group=$size
        [ "$type" != "-" ] && group+=" $type"
        case "$form" in *DIMM) group+=" $form" ;; esac
        [ -n "$ecc" ] && group+=" $ecc"
        for ((j = 0; j < n_g; j++)); do
            [ "${G_key[j]}" = "$group" ] && break
        done
        if [ "$j" -eq "$n_g" ]; then G_key[n_g]=$group; G_count[n_g]=0; n_g=$((n_g + 1)); fi
        G_count[j]=$(( G_count[j] + 1 ))
    done

    if [ "$n_r" -eq 0 ]; then
        [ "$DEBUG" = true ] && echo "Memory Modules: ${BLUE}N/A (no module data in DMI)${NC}"
        return 0
    fi

    local summary="" extra="$n_r/$slots slots"
    for ((j = 0; j < n_g; j++)); do
        summary+="${summary:+ + }${G_count[j]} x ${G_key[j]}"
    done
    if [ "$detail" = true ] && [ "$max_mb" -gt 0 ]; then
        _dm_size "$max_mb"; extra+=", max $DM_S"
    fi
    echo "Memory Modules: ${BLUE}${summary}${NC} ($extra)"

    [ "$detail" = true ] || return 0

    # Per-module table; widths follow the content
    local -a head=("SLOT" "SIZE" "TYPE" "FORM" "ECC" "RANK" "VOLT" "VENDOR" "PART NUMBER" "SERIAL")
    local -a w=() cells=()
    local c pad out
    for ((c = 0; c < 10; c++)); do w[c]=${#head[c]}; done
    for ((i = 0; i < n_r; i++)); do
        cells=("${R_slot[i]}" "${R_size[i]}" "${R_type[i]}" "${R_form[i]}" "${R_ecc[i]}" "${R_rank[i]}" "${R_volt[i]}" "${R_vendor[i]}" "${R_part[i]}" "${R_serial[i]}")
        for ((c = 0; c < 10; c++)); do
            [ "${#cells[c]}" -gt "${w[c]}" ] && w[c]=${#cells[c]}
        done
    done
    for ((i = -1; i < n_r; i++)); do
        if [ "$i" -lt 0 ]; then
            cells=("${head[@]}")
        else
            cells=("${R_slot[i]}" "${R_size[i]}" "${R_type[i]}" "${R_form[i]}" "${R_ecc[i]}" "${R_rank[i]}" "${R_volt[i]}" "${R_vendor[i]}" "${R_part[i]}" "${R_serial[i]}")
        fi
        out=" "
        for ((c = 0; c < 10; c++)); do
            printf -v pad '%*s' $(( w[c] - ${#cells[c]} )) ''
            if [ "$c" -eq 1 ]; then out+=" ${pad}${cells[c]} "; else out+=" ${cells[c]}${pad} "; fi
        done
        [ "$i" -ge 0 ] && [ -n "${R_note[i]}" ] && out+=" ${BLUE}${R_note[i]}${NC}"
        out=${out%"${out##*[! ]}"}
        if [ "$i" -lt 0 ]; then echo "${BLUE}${out}${NC}"; else echo "$out"; fi
    done
    [ -n "$empty" ] && echo "  Empty slots: $empty"
    return 0
}

# Check for GPU(s): names discrete cards, tells integrated (CPU) graphics, onboard BMC
# video and hypervisor display adapters apart; full device details in debug/full mode
check_gpu() {
    local gpus=()
    local gpu_count=0

    # Check for NVIDIA
    local nvidia_info=""
    local -a nv_names=()
    local n_nv=0 nv_name
    if command -v nvidia-smi >/dev/null 2>&1; then
        nvidia_info=$(nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null)
        while IFS=',' read -r nv_name _; do
            [ -n "$nv_name" ] || continue
            nv_names[n_nv]=$nv_name; n_nv=$((n_nv + 1))
        done <<< "$nvidia_info"
    fi

    # Summary entries: identical adapters are counted together
    local -a K_label=() K_kind=() K_count=()
    local n_k=0 k

    # _gpu_add <label> <kind>: count an adapter in the summary
    _gpu_add() {
        for ((k = 0; k < n_k; k++)); do
            [ "${K_label[k]}" = "$1" ] && break
        done
        if [ "$k" -eq "$n_k" ]; then K_label[n_k]=$1; K_kind[n_k]=$2; K_count[n_k]=0; n_k=$((n_k + 1)); fi
        K_count[k]=$(( K_count[k] + 1 ))
    }

    # lspci in machine-readable form: address "class" "vendor" "device" [-rNN]
    if command -v lspci >/dev/null 2>&1; then
        local pci line addr class vendor device rev lc bus slot short model kind label nv_seen=0
        local pci_id virt
        local re_mm='^([0-9a-fA-F:.]+) "([^"]*)" "([^"]*)" "([^"]*)"(.*)$'
        local re_rev=' -r([0-9a-fA-F]+)'
        # Numeric vendor:device IDs by address. Names cannot be relied on: with an old or
        # missing PCI ID database lspci only prints "Vendor 1234" "Device 1111".
        local -A pci_ids
        local re_ids='^([0-9a-fA-F:.]+) "[^"]*" "([0-9a-fA-F]{4})" "([0-9a-fA-F]{4})"'
        while IFS= read -r line; do
            [[ $line =~ $re_ids ]] || continue
            pci_ids[${BASH_REMATCH[1]}]="${BASH_REMATCH[2],,}:${BASH_REMATCH[3],,}"
        done <<< "$(lspci -mm -n 2>/dev/null)"
        local re_intel_igpu='HD Graphics|UHD Graphics|Iris (Plus|Pro|Xe) Graphics|Integrated Graphics'
        # AMD processors with graphics, by lspci code name (fallback for the bus checks below)
        local re_amd_apu='Wrestler|Sumo|Trinity|Richland|Kaveri|Kabini|Mullins|Beema|Carrizo|Bristol Ridge|Stoney|Raven|Picasso|Renoir|Lucienne|Cezanne|Barcelo|Rembrandt|Mendocino|Raphael|Phoenix|Hawk ?Point|Granite Ridge|Strix|Krackan|Van ?Gogh|Dragon Range|Fire Range|^RS[0-9]{3}'
        pci=$'\n'$(lspci -mm 2>/dev/null)
        while IFS= read -r line; do
            [[ $line =~ $re_mm ]] || continue
            addr=${BASH_REMATCH[1]}; class=${BASH_REMATCH[2]}; vendor=${BASH_REMATCH[3]}
            device=${BASH_REMATCH[4]}; rev=${BASH_REMATCH[5]}
            case "$class" in
                "VGA compatible controller"|"3D controller"|"Display controller") ;;
                *) continue ;;
            esac
            if [[ $rev =~ $re_rev ]]; then rev=" (rev ${BASH_REMATCH[1]})"; else rev=""; fi
            gpu_count=$((gpu_count + 1))

            # Display adapters emulated by a hypervisor: by PCI ID first, then by name
            pci_id=${pci_ids[$addr]:-}
            virt=""
            case "$pci_id" in
                1013:00b8) virt="Cirrus Logic, older QEMU" ;;
                1234:1111) virt="QEMU Standard VGA" ;;
                1af4:1050) virt="VirtIO GPU" ;;
                1b36:0100) virt="QXL, QEMU with SPICE" ;;
                1414:5353) virt="Hyper-V Synthetic Video" ;;
                15ad:0405) virt="VMware SVGA II" ;;
                80ee:beef) virt="VirtualBox Graphics Adapter" ;;
            esac
            if [ -z "$virt" ]; then
                lc="$vendor $device"; lc=${lc,,}
                case "$lc" in
                    *virtio*) virt="VirtIO GPU" ;;
                    *qxl*) virt="QXL" ;;
                    *vmware*) virt="VMware SVGA" ;;
                    *virtualbox*) virt="VirtualBox Graphics Adapter" ;;
                    *cirrus*) virt="Cirrus Logic" ;;
                    *bochs*) virt="Bochs" ;;
                    *hyper-v*) virt="Hyper-V Video" ;;
                esac
            fi
            if [ -n "$virt" ]; then
                if [[ $vendor == "Vendor "* ]] || [[ $device == "Device "* ]]; then
                    gpus+=("$class: $virt [$pci_id]$rev")
                else
                    gpus+=("$class: $vendor $device$rev")
                fi
                _gpu_add "Virtual graphics ($virt)" virtual
                continue
            fi
            gpus+=("$class: $vendor $device$rev")

            # Marketing name is the bracketed part: "GA102 [GeForce RTX 3090]"
            model=$device
            if [[ $device == *" ["*"]" ]]; then model=${device##*\[}; model=${model%\]}; fi
            bus=${addr%:*}; bus=${bus##*:}; slot=${addr##*:}
            kind=discrete
            case "$vendor" in
                *NVIDIA*|*nVidia*)
                    short="NVIDIA"
                    # Card newer than the local PCI ID database: ask the driver for its name
                    if [[ $model == "Device "* ]] && [ -n "${nv_names[nv_seen]:-}" ]; then
                        model=${nv_names[nv_seen]}
                    fi
                    nv_seen=$((nv_seen + 1)) ;;
                *Intel*)
                    short="Intel"
                    # Processor graphics always sits at 00:02.0; add-in cards are behind a bridge
                    if [ "$bus" = "00" ] && [ "$slot" = "02.0" ]; then
                        kind=integrated
                    elif [[ $device =~ $re_intel_igpu ]] && [[ $device != *"Xe MAX"* ]]; then
                        kind=integrated
                    fi ;;
                *"Advanced Micro Devices"*|*"AMD/ATI"*|"ATI "*)
                    short="AMD"
                    # Processor graphics is on the root bus (older APUs) or shares its bus
                    # with the CPU's security processor (Ryzen); cards never do either
                    if [ "$bus" = "00" ] || [[ $pci == *$'\n'"${addr%.*}."[1-7]' "Encryption controller"'* ]]; then
                        kind=integrated
                    elif [[ $device =~ $re_amd_apu ]]; then
                        kind=integrated
                    fi ;;
                *ASPEED*|*Matrox*|*Hisilicon*|*Huawei*|*XGI*)
                    # Basic video output of a server's management controller
                    short=${vendor%% *}
                    kind=onboard ;;
                *)
                    short=$vendor ;;
            esac
            model=${model#"$short "}
            model=${model%" Integrated Graphics Controller"}
            # Adapter newer than the local PCI ID database
            [[ $model == "Device "* ]] && model="unrecognised model, PCI ID ${model#Device }"
            case "$kind" in
                integrated) label="Integrated $short graphics ($model)" ;;
                onboard) label="Onboard $short graphics (BMC)" ;;
                *) label="$short $model" ;;
            esac
            # Neither the vendor nor the model is in the local PCI ID database
            if [[ $vendor == "Vendor "* ]] && [ -n "$pci_id" ]; then
                label="Unrecognised adapter (PCI ID $pci_id)"
            fi
            _gpu_add "$label" "$kind"
        done <<< "$pci"
    fi

    # Cards first, then processor graphics, then BMC video, then hypervisor adapters
    local summary="" want
    for want in discrete integrated onboard virtual; do
        for ((k = 0; k < n_k; k++)); do
            [ "${K_kind[k]}" = "$want" ] || continue
            summary+="${summary:+, }"
            [ "${K_count[k]}" -gt 1 ] && summary+="${K_count[k]} x "
            summary+=${K_label[k]}
        done
    done

    # Check for AMD
    local amd_info=""
    if command -v rocm-smi >/dev/null 2>&1; then
        amd_info=$(rocm-smi --showproductname 2>/dev/null | grep -v "^==")
    fi
    
    # Output
    if [ "$gpu_count" -eq 0 ]; then
        if [ "$DEBUG" = true ]; then
            echo "GPU: ${BLUE}None detected${NC}"
        fi
    else
        echo "GPU: ${BLUE}${summary}${NC}"
        
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Devices:"
            for gpu in "${gpus[@]}"; do
                echo "  $gpu"
            done
            
            if [ -n "$nvidia_info" ]; then
                echo "NVIDIA Details:"
                echo "$nvidia_info" | while IFS=',' read -r name mem driver; do
                    echo "  $name - Memory: $mem, Driver: $driver"
                done
            fi
            
            if [ -n "$amd_info" ]; then
                echo "AMD Details:"
                local amd_line
                while IFS= read -r amd_line; do
                    echo "  $amd_line"
                done <<< "$amd_info"
            fi
        fi
    fi
}

# Temperatures from the kernel's thermal zones on one line (hottest reading per sensor
# type); every zone with its critical trip point in debug/full mode. Bare metal only.
check_sensors() {
    local detail=false
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then detail=true; fi

    # Virtual machines and containers have no sensors of their own: stay silent
    if command -v systemd-detect-virt >/dev/null 2>&1; then
        if systemd-detect-virt >/dev/null 2>&1 && [[ $(systemd-detect-virt 2>/dev/null) != none ]]; then
            return 0
        fi
    elif grep -q '^flags.*[[:space:]]hypervisor' /proc/cpuinfo 2>/dev/null; then
        return 0
    fi

    local -a Z_zone=() Z_type=() Z_temp=() Z_crit=() K_type=() K_temp=()
    local n_z=0 n_k=0 z type raw temp crit trip trip_type i k w_zone=0 w_type=0
    local re_int='^-?[0-9]+$'

    # The three globs list the zones in numeric order (zone2 before zone10)
    for z in /sys/class/thermal/thermal_zone[0-9] /sys/class/thermal/thermal_zone[0-9][0-9] \
             /sys/class/thermal/thermal_zone[0-9][0-9][0-9]; do
        [ -e "$z/temp" ] || continue
        # Reading fails on zones whose device is switched off (Wi-Fi, some ACPI zones)
        raw=""
        { read -r raw < "$z/temp"; } 2>/dev/null
        [[ $raw =~ $re_int ]] || continue
        temp=$(( raw / 1000 ))    # the kernel reports millidegrees Celsius
        # Unpopulated sensors report values such as -273
        if [ "$temp" -lt -40 ] || [ "$temp" -gt 200 ]; then continue; fi
        type=""
        { read -r type < "$z/type"; } 2>/dev/null
        [ -n "$type" ] || type=${z##*/}

        crit=""
        if [ "$detail" = true ]; then
            for trip in "$z"/trip_point_*_type; do
                [ -e "$trip" ] || continue
                trip_type=""
                { read -r trip_type < "$trip"; } 2>/dev/null
                [ "$trip_type" = "critical" ] || continue
                raw=""
                { read -r raw < "${trip%_type}_temp"; } 2>/dev/null
                if [[ $raw =~ $re_int ]] && [ "$raw" -gt 0 ]; then crit=$(( raw / 1000 )); fi
                break
            done
        fi

        Z_zone[n_z]=${z##*/}; Z_type[n_z]=$type; Z_temp[n_z]=$temp; Z_crit[n_z]=$crit
        [ "${#Z_zone[n_z]}" -gt "$w_zone" ] && w_zone=${#Z_zone[n_z]}
        [ "${#type}" -gt "$w_type" ] && w_type=${#type}
        n_z=$((n_z + 1))

        # Summary keeps the hottest reading of each sensor type
        for ((k = 0; k < n_k; k++)); do
            [ "${K_type[k]}" = "$type" ] && break
        done
        if [ "$k" -eq "$n_k" ]; then
            K_type[n_k]=$type; K_temp[n_k]=$temp; n_k=$((n_k + 1))
        elif [ "$temp" -gt "${K_temp[k]}" ]; then
            K_temp[k]=$temp
        fi
    done

    # Many servers expose no thermal zones
    if [ "$n_z" -eq 0 ]; then
        [ "$DEBUG" = true ] && echo "Sensors: ${BLUE}N/A (no thermal zones)${NC}"
        return 0
    fi

    # Green below 75C, yellow from 75C to 93C, red above; result in SN_C
    _sn_color() {
        if [ "$1" -lt 75 ]; then
            SN_C=$GREEN
        elif [ "$1" -le 93 ]; then
            SN_C=$YELLOW
        else
            SN_C=$RED
        fi
    }

    local summary="" pad_zone pad_type cell line
    for ((k = 0; k < n_k; k++)); do
        _sn_color "${K_temp[k]}"
        summary+="${summary:+, }${K_type[k]} ${SN_C}${K_temp[k]}C${NC}"
    done
    echo "Sensors: $summary"

    [ "$detail" = true ] || return 0
    for ((i = 0; i < n_z; i++)); do
        _sn_color "${Z_temp[i]}"
        printf -v pad_zone '%*s' $(( w_zone - ${#Z_zone[i]} )) ''
        printf -v pad_type '%*s' $(( w_type - ${#Z_type[i]} )) ''
        printf -v cell '%4s' "${Z_temp[i]}C"
        line="  ${Z_zone[i]}${pad_zone}  ${Z_type[i]}${pad_type}  ${SN_C}${cell}${NC}"
        [ -n "${Z_crit[i]}" ] && line+="  (critical at ${Z_crit[i]}C)"
        echo "$line"
    done
    return 0
}

# Display current time in UTC and time synchronization service
check_time() {
    local time_output
    local sync=""
    [ -n "$(command -v ntpq)" ] && ntpq -p >/dev/null 2>&1 && sync+="NTP "
    [ -n "$(systemctl is-active systemd-timesyncd 2>/dev/null)" ] && sync+="timesyncd "
    [ -n "$(command -v chronyc)" ] && chronyc tracking >/dev/null 2>&1 && sync+="chrony "
    time_output=$(date -u +"%Y %b %d (%a) %H:%M" 2>/dev/null || echo "Unknown")
    if [ "$time_output" = "Unknown" ]; then
        echo "${YELLOW}Time: No data available${NC}"
        return
    fi
    if [ -n "$sync" ]; then
        echo "${NC}Time: ${BLUE}$time_output${NC}, Service: ${BLUE}$sync${NC}"
    else
        echo "${NC}Time: ${BLUE}$time_output${NC}, ${RED}Service: No Time Service${NC}"
    fi
}

# Report system uptime
check_uptime() {
    local uptime_seconds
    uptime_seconds=$(cut -d. -f1 /proc/uptime 2>/dev/null || echo "Unknown")
    if [ "$uptime_seconds" = "Unknown" ]; then
        echo "${YELLOW}Uptime: No data available${NC}"
        return
    fi
    if [ "$uptime_seconds" -lt 600 ]; then
        echo "${NC}Uptime: ${GREEN}Freshly rebooted${NC}"
    else
        echo "${NC}Uptime: ${BLUE}$(uptime -p 2>/dev/null | sed 's/up //' || echo "Unknown")${NC}"
    fi
}

# Display system load averages
check_load() {
    local load load_output
    load=$(uptime 2>/dev/null | awk -F'load average:' '{print $2}' | awk '{print $1}' | tr -d ',' || echo "N/A")
    load_output=$(uptime 2>/dev/null | awk -F'load average:' '{print $2}' | sed 's/^[ \t]*//' || echo "Unknown")
    if [ "$load" = "N/A" ] || [ "$load_output" = "Unknown" ]; then
        echo "${YELLOW}Load: No data available${NC}"
        return
    fi
    if awk "BEGIN {exit !($load < 1.0)}"; then
        echo "${NC}Load: ${GREEN}$load_output${NC}"
    else
        echo "${NC}Load: ${RED}$load_output${NC}"
    fi
}

# Show distribution name and EOL date if available
check_distro() {
    local distro birthday root_dev birth fs_raw
    distro=$(cat /etc/os-release 2>/dev/null | grep PRETTY_NAME | cut -d'"' -f2 || echo "Unknown")
    if [ "$distro" = "Unknown" ]; then
        echo "${YELLOW}OS: No data available${NC}"
        return
    fi
    
    # Helper function to convert to ISO date (GNU date -d "" returns today, so guard empty input)
    iso_date() { [ -n "${1:-}" ] && date -d "$1" +%Y-%m-%d 2>/dev/null || echo ""; }
    
    # Detect OS birthday through various methods
    birthday=""
    
    # Method 1: ext2/3/4 filesystem creation time
    root_dev=$(findmnt -n -o SOURCE / 2>/dev/null || true)
    if [ -n "$root_dev" ] && command -v tune2fs >/dev/null 2>&1; then
        fs_raw=$(tune2fs -l "$root_dev" 2>/dev/null | sed -n 's/^Filesystem created:[[:space:]]*//p')
        birthday=$(iso_date "$fs_raw")
    fi
    
    # Method 2: stat birth time (if supported)
    if [ -z "$birthday" ]; then
        birth=$(stat -c '%w' / 2>/dev/null || true)
        [ "$birth" != "-" ] && [ -n "$birth" ] && birthday=$(iso_date "$birth")
    fi
    
    # Method 3: btrfs creation time
    if [ -z "$birthday" ] && command -v btrfs >/dev/null 2>&1; then
        fs_raw=$(btrfs subvolume show / 2>/dev/null | sed -n 's/^[[:space:]]*Creation time:[[:space:]]*//p')
        birthday=$(iso_date "$fs_raw")
    fi
    
    # Method 4: Debian/Ubuntu installer log
    if [ -z "$birthday" ] && [ -f /var/log/installer/syslog ]; then
        birthday=$(iso_date "$(stat -c '%y' /var/log/installer/syslog)")
    fi
    
    # Method 5: RPM-based systems (RHEL, CentOS, Fedora, etc.)
    if [ -z "$birthday" ] && command -v rpm >/dev/null 2>&1; then
        fs_raw=$(rpm -q --qf '%{installtime:date}' basesystem 2>/dev/null || \
                 rpm -q --qf '%{installtime:date}' setup 2>/dev/null || true)
        birthday=$(iso_date "$fs_raw")
    fi
    
    # Method 6: machine-id fallback
    if [ -z "$birthday" ] && [ -f /etc/machine-id ]; then
        birthday=$(iso_date "$(stat -c '%y' /etc/machine-id)")
    fi
    
    # EOL lookup by os-release ID and VERSION_ID: exact version first, then major version
    local eol="" os_id os_ver
    # shellcheck source=/dev/null
    os_id=$( . /etc/os-release 2>/dev/null; echo "${ID:-}" )
    # shellcheck source=/dev/null
    os_ver=$( . /etc/os-release 2>/dev/null; echo "${VERSION_ID:-}" )
    os_ver=${os_ver%.0}
    # CentOS Linux and CentOS Stream share an ID but not a lifecycle
    [ "$os_id" = "centos" ] && [[ $distro == *Stream* ]] && os_id="centos-stream"
    if [ -n "$os_id" ] && [ -n "$os_ver" ]; then
        eol=${DISTRO_EOL["$os_id $os_ver"]:-}
        if [ -z "$eol" ]; then
            case "$os_id" in
                sles*|opensuse*) ;;    # every service pack has its own date
                *) eol=${DISTRO_EOL["$os_id ${os_ver%%.*}"]:-} ;;
            esac
        fi
    fi

    # Build output string
    local output="${NC}OS: ${BLUE}$distro${NC}"
    
    # Add birthday if found
    if [ -n "$birthday" ]; then
        output="$output ${BLUE}(~Birth: $birthday)${NC}"
    fi
    
    # Add EOL if available
    if [ -n "$eol" ]; then
        output="$output ${GREEN}(EOL: $eol)${NC}"
    fi
    
    echo "$output"
}

# Check kernel version and detect pending updates
check_kernel() {
    local current_kernel pending_kernel=""
    current_kernel=$(uname -r)
    
    # Detect pending kernel (different methods per distro)
    if command -v linux-version >/dev/null 2>&1; then
        # Debian/Ubuntu: Use linux-version to compare
        local installed_kernels
        installed_kernels=$(linux-version list 2>/dev/null | sort -V)
        local latest_installed
        latest_installed=$(echo "$installed_kernels" | tail -1)
        if [ "$latest_installed" != "$current_kernel" ] && [ -n "$latest_installed" ]; then
            pending_kernel="$latest_installed"
        fi
    elif [ -d /boot ]; then
        # Generic: Check /boot for newer kernels
        local latest_boot_kernel
        latest_boot_kernel=$(find /boot -maxdepth 1 -name 'vmlinuz-*' 2>/dev/null | sed 's|^/boot/vmlinuz-||' | sort -V | tail -1)
        if [ "$latest_boot_kernel" != "$current_kernel" ] && [ -n "$latest_boot_kernel" ]; then
            pending_kernel="$latest_boot_kernel"
        fi
    fi
    
    # RHEL/CentOS/Fedora: Check installed kernel packages
    if [ -z "$pending_kernel" ] && command -v rpm >/dev/null 2>&1; then
        local latest_rpm_kernel
        latest_rpm_kernel=$(rpm -q kernel --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' 2>/dev/null | sort -V | tail -1)
        if [ "$latest_rpm_kernel" != "$current_kernel" ] && [ -n "$latest_rpm_kernel" ]; then
            pending_kernel="$latest_rpm_kernel"
        fi
    fi
    
    # Build output
    local output="Kernel: ${GREEN}$current_kernel${NC}"
    if [ -n "$pending_kernel" ]; then
        output="$output ${YELLOW}(pending: $pending_kernel)${NC}"
    fi
    
    echo "$output"
    
    # Debug/Full mode: show more details
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Kernel build: $(uname -v)"
        if [ -n "$pending_kernel" ]; then
            echo "${YELLOW}Note: System requires reboot to load pending kernel${NC}"
        fi
        
        # Show all installed kernels
        if command -v linux-version >/dev/null 2>&1; then
            echo "All installed kernels:"
            linux-version list 2>/dev/null | sed 's/^/  /'
        elif command -v rpm >/dev/null 2>&1; then
            echo "All installed kernels:"
            rpm -q kernel 2>/dev/null | sed 's/^/  /'
        fi
    fi
}

# Check for active Pro subscriptions (only on distros with subscription systems)
check_sub() {
    local output="" details="" subscription="" status="" expiry="" distro="" color=""

    # Proxmox products run on Debian but have their own, optional, subscription
    local pmx_name="" pmx_out=""
    if command -v pvesubscription >/dev/null 2>&1; then
        pmx_name="Proxmox VE"
        pmx_out=$(pvesubscription get 2>/dev/null)
    elif command -v pmgsubscription >/dev/null 2>&1; then
        pmx_name="Proxmox Mail Gateway"
        pmx_out=$(pmgsubscription get 2>/dev/null)
    elif command -v proxmox-backup-manager >/dev/null 2>&1; then
        pmx_name="Proxmox Backup Server"
        pmx_out=$(proxmox-backup-manager subscription get 2>/dev/null)
    fi
    if [ -n "$pmx_name" ]; then
        local line key val pmx_status="" pmx_product="" pmx_due="" pmx_sockets="" pmx_check="" pmx_msg=""
        while IFS= read -r line; do
            [[ $line == *:* ]] || continue
            key=${line%%:*}; val=${line#*:}; val=${val# }
            case "$key" in
                status) pmx_status=${val,,} ;;
                productname) pmx_product=$val ;;
                nextduedate) pmx_due=$val ;;
                sockets) pmx_sockets=$val ;;
                checktime) pmx_check=$val ;;
                message) pmx_msg=$val ;;
            esac
        done <<< "$pmx_out"

        case "$pmx_status" in
            active)
                echo "Subscription: ${GREEN}Active${NC} (${pmx_product:-$pmx_name}${pmx_due:+, next due: $pmx_due})" ;;
            notfound)
                echo "Subscription: ${BLUE}None${NC} ($pmx_name, no subscription key installed)" ;;
            new)
                echo "Subscription: ${YELLOW}Pending${NC} ($pmx_name, key installed but not verified yet)" ;;
            expired|invalid|suspended)
                echo "Subscription: ${RED}${pmx_status^}${NC} (${pmx_product:-$pmx_name}${pmx_due:+, due date: $pmx_due})" ;;
            *)
                echo "Subscription: ${YELLOW}Unknown${NC} ($pmx_name, status could not be read)" ;;
        esac

        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            [ -n "$pmx_status" ] && echo "Status: $pmx_status"
            [ -n "$pmx_product" ] && echo "Product: $pmx_product"
            [ -n "$pmx_sockets" ] && echo "Sockets: $pmx_sockets"
            [ -n "$pmx_due" ] && echo "Next due: $pmx_due"
            if [[ $pmx_check =~ ^[0-9]+$ ]]; then
                pmx_check=$(date -d "@$pmx_check" '+%Y-%m-%d %H:%M' 2>/dev/null) && echo "Last checked: $pmx_check"
            fi
            [ -n "$pmx_msg" ] && [ "$pmx_status" != "active" ] && echo "Message: $pmx_msg"
        fi
        return 0
    fi

    # Red Hat Enterprise Linux (RHEL) or Oracle Linux with subscription-manager
    if [ -f "/etc/redhat-release" ] && command -v subscription-manager >/dev/null 2>&1; then
        # Check if it's actually RHEL or Oracle Linux (not Rocky/Alma/CentOS which are free)
        if grep -qiE 'Red Hat Enterprise|Oracle Linux' /etc/redhat-release 2>/dev/null; then
            distro="Red Hat"
            status=$(subscription-manager status 2>/dev/null | grep -i "Overall Status" | awk '{print $NF}' || echo "Unknown")
            expiry=$(subscription-manager list --installed 2>/dev/null | grep -i "Ends" | awk '{print $NF}' | head -1 || echo "Unknown")
        else
            # Rocky/Alma/CentOS don't have subscriptions
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "${NC}Subscription: ${BLUE}N/A${NC} ${GREEN}(distro doesn't use subscriptions)${NC}"
            fi
            return 0
        fi

    # Ubuntu Pro (ESM) - only if ua tool is installed
    elif grep -qi ubuntu /etc/os-release 2>/dev/null && command -v ua >/dev/null 2>&1; then
        distro="Ubuntu Pro"
        status=$(ua status --format json 2>/dev/null | grep -oP '(?<="esm-apps":\{"status":")[^"]+' || echo "Unknown")
        expiry=$(ua status 2>/dev/null | grep -oP 'expires:\s*\K\S+' | head -1 || echo "Unknown")

    # SUSE Linux Enterprise Server (SLES) - not openSUSE
    elif [ -f "/etc/os-release" ] && grep -qi "SUSE Linux Enterprise" /etc/os-release && command -v SUSEConnect >/dev/null 2>&1; then
        distro="SUSE"
        if SUSEConnect --status-text 2>/dev/null | grep -qi "Product.*Registered"; then
            status="enabled"
            expiry=$(SUSEConnect -s 2>/dev/null | grep -oP '\d{4}-\d{2}-\d{2}' | sort | tail -1 || echo "Unknown")
        else
            status="disabled"
            expiry="Unknown"
        fi

    else
        # Skip check silently for distros without subscriptions (Debian, Rocky, Alma, etc.)
        # But show message in debug/full mode
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "${NC}Subscription: ${BLUE}N/A${NC} ${GREEN}(distro doesn't use subscriptions)${NC}"
        fi
        return 0
    fi

    # Build output message
    if [ "$status" = "Current" ] || [ "$status" = "enabled" ]; then
        subscription="Active ($distro, expires: $expiry)"
        color="${YELLOW}"
    elif [ "$status" != "Unknown" ]; then
        subscription="Expired/inactive ($distro, status: $status, last valid: $expiry)"
        color="${RED}"
    fi

    # Final output control
    if [ -n "$subscription" ]; then
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "${NC}Subscription: ${color}$subscription${NC}"
            echo "Status: $status"
            echo "Expiry: $expiry"
        else
            echo "${NC}Subscription: ${color}$subscription${NC}"
        fi
    fi
}

# Check for cluster/HA software
check_cluster() {
    local cluster_tech=()
    local details=()
    
    # Check for Pacemaker
    if command -v crm >/dev/null 2>&1 || command -v pcs >/dev/null 2>&1 || [ -d "/var/lib/pacemaker" ]; then
        cluster_tech+=("Pacemaker")
        details+=("Pacemaker")
    fi
    
    # Check for Corosync
    if command -v corosync-quorumtool >/dev/null 2>&1 || [ -f "/etc/corosync/corosync.conf" ]; then
        cluster_tech+=("Corosync")
        details+=("Corosync")
    fi
    
    # Check for DRBD
    if command -v drbdadm >/dev/null 2>&1 || [ -f "/proc/drbd" ] || [ -f "/etc/drbd.conf" ]; then
        cluster_tech+=("DRBD")
        details+=("DRBD")
    fi
    
    # Check for Keepalived
    if command -v keepalived >/dev/null 2>&1 || [ -f "/etc/keepalived/keepalived.conf" ]; then
        cluster_tech+=("Keepalived")
        details+=("Keepalived")
    fi
    
    # Check for Heartbeat (legacy)
    if command -v heartbeat >/dev/null 2>&1 || [ -d "/etc/ha.d" ]; then
        cluster_tech+=("Heartbeat")
        details+=("Heartbeat")
    fi
    
    # Check for cluster filesystems
    if command -v gfs2_tool >/dev/null 2>&1 || lsmod 2>/dev/null | grep -q gfs2; then
        cluster_tech+=("GFS2")
        details+=("GFS2")
    fi
    
    if command -v ocfs2 >/dev/null 2>&1 || lsmod 2>/dev/null | grep -q ocfs2; then
        cluster_tech+=("OCFS2")
        details+=("OCFS2")
    fi
    
    # Check for Galera (MySQL/MariaDB clustering)
    if command -v mysql >/dev/null 2>&1 && mysql -V 2>/dev/null | grep -qi galera; then
        cluster_tech+=("Galera")
        details+=("Galera")
    fi
    
    # Check for Redis Cluster/Sentinel
    if command -v redis-cli >/dev/null 2>&1; then
        if redis-cli --version 2>/dev/null | grep -q redis; then
            if systemctl is-active redis-sentinel >/dev/null 2>&1 || [ -f "/etc/redis/sentinel.conf" ]; then
                cluster_tech+=("Redis Sentinel")
                details+=("Redis Sentinel")
            fi
        fi
    fi
    
    # Check for MongoDB Replica Set
    if command -v mongod >/dev/null 2>&1 && grep -q "replSet" /etc/mongod.conf 2>/dev/null; then
        cluster_tech+=("MongoDB Replica Set")
        details+=("MongoDB Replica Set")
    fi
    
    # Check for etcd
    if command -v etcd >/dev/null 2>&1 || command -v etcdctl >/dev/null 2>&1; then
        cluster_tech+=("etcd")
        details+=("etcd")
    fi
    
    # Check for Consul
    if command -v consul >/dev/null 2>&1; then
        cluster_tech+=("Consul")
        details+=("Consul")
    fi
    
    # Check for ZooKeeper
    if command -v zkServer.sh >/dev/null 2>&1 || [ -d "/etc/zookeeper" ]; then
        cluster_tech+=("ZooKeeper")
        details+=("ZooKeeper")
    fi
    
    # Check for HAProxy (often used with clusters)
    if command -v haproxy >/dev/null 2>&1 || [ -f "/etc/haproxy/haproxy.cfg" ]; then
        cluster_tech+=("HAProxy")
        details+=("HAProxy")
    fi
    
    # Check for Kubernetes (any variant, worker or control plane)
    if command -v kubectl >/dev/null 2>&1 || command -v kubelet >/dev/null 2>&1 || [ -d "/etc/kubernetes" ] || [ -f "/var/lib/kubelet/config.yaml" ]; then
        local k8s_role=""
        cluster_tech+=("Kubernetes")
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            # Determine role
            if [ -f "/etc/kubernetes/manifests/kube-apiserver.yaml" ] || [ -f "/etc/kubernetes/admin.conf" ]; then
                k8s_role="control-plane"
            else
                k8s_role="worker"
            fi
            details+=("Kubernetes ($k8s_role)")
        fi
    fi
    
    # Check for K3s (lightweight Kubernetes)
    if command -v k3s >/dev/null 2>&1 || [ -f "/etc/rancher/k3s/k3s.yaml" ]; then
        if [ -z "${cluster_tech##*Kubernetes*}" ]; then
            : # Already detected as Kubernetes
        else
            cluster_tech+=("K3s")
        fi
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            local k3s_role="unknown"
            if systemctl is-active k3s >/dev/null 2>&1; then
                k3s_role="server"
            elif systemctl is-active k3s-agent >/dev/null 2>&1; then
                k3s_role="agent"
            fi
            details+=("K3s ($k3s_role)")
        fi
    fi
    
    # Check for MicroK8s
    if command -v microk8s >/dev/null 2>&1 || [ -d "/var/snap/microk8s" ]; then
        if printf '%s\0' "${cluster_tech[@]}" | grep -Fxqz -- Kubernetes; then
            : # Already detected as Kubernetes
        else
            cluster_tech+=("MicroK8s")
        fi
        details+=("MicroK8s")
    fi
    
    # Check for Docker Swarm
    if command -v docker >/dev/null 2>&1; then
        local swarm_status
        swarm_status=$(docker info --format '{{.Swarm.LocalNodeState}}' 2>/dev/null)
        if [ "$swarm_status" != "inactive" ]; then
            cluster_tech+=("Docker Swarm")
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                local swarm_role
                swarm_role=$(docker info --format '{{.Swarm.ControlAvailable}}' 2>/dev/null)
                if [ "$swarm_role" = "true" ]; then
                    details+=("Docker Swarm (manager)")
                else
                    details+=("Docker Swarm (worker)")
                fi
            fi
        fi
    fi
    
    # Check for Nomad (HashiCorp orchestrator)
    if command -v nomad >/dev/null 2>&1; then
        cluster_tech+=("Nomad")
        details+=("Nomad")
    fi
    
    # Check for RKE (Rancher Kubernetes Engine)
    if command -v rke >/dev/null 2>&1 || [ -f "/etc/kubernetes/ssl/kube-ca.pem" ] || [ -d "/opt/rke" ]; then
        cluster_tech+=("RKE")
        details+=("RKE")
    fi
    
    # Check for Rancher (management platform)
    if command -v rancher >/dev/null 2>&1 || systemctl is-active rancher >/dev/null 2>&1 || [ -d "/var/lib/rancher" ]; then
        cluster_tech+=("Rancher")
        details+=("Rancher")
    fi
    
    # Check for Longhorn (distributed block storage for Kubernetes)
    if kubectl get ns longhorn-system >/dev/null 2>&1 || [ -d "/var/lib/longhorn" ] || systemctl is-active longhorn-manager >/dev/null 2>&1; then
        cluster_tech+=("Longhorn")
        details+=("Longhorn")
    fi
    
    # Output results
    if [ "${#cluster_tech[@]}" -gt 0 ]; then
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Cluster/HA: ${YELLOW}Detected${NC}"
            echo "Details:"
            printf " - ${YELLOW}%s${NC}\n" "${details[@]}"
        else
            echo "Cluster/HA: ${YELLOW}${cluster_tech[*]}${NC}"
        fi
    else
        echo "Cluster/HA: ${GREEN}None detected${NC}"
    fi
}

# Storage overview as one compact table: block device tree with filesystem usage,
# LVM volume groups and thin pools, ZFS pools, Ceph, MD RAID state and network mounts
# shellcheck disable=SC2017  # byte counts are divided first so that x * 100 cannot overflow 64 bits
check_disks() {
    local detail=false
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then detail=true; fi

    local name_max=34 mnt_max=28 bar_width=10
    if [ "$detail" = true ]; then name_max=48; mnt_max=44; fi

    # Run a command with a time limit when timeout(1) exists (stale mounts, dead monitors)
    _dk_timed() {
        local secs=$1
        shift
        if command -v timeout >/dev/null 2>&1; then
            timeout -k 2 "$secs" "$@"
        else
            "$@"
        fi
    }

    # Bytes to human readable in lsblk style (931.5G, 30G); result in DK_H
    _dk_human() {
        local b=${1:-} div=1 i=0 t units=BKMGTPE
        DK_H=""
        [[ $b =~ ^[0-9]+$ ]] || return 0
        if [ "${#b}" -gt 17 ]; then b=$((b / 1024)); i=1; fi
        while [ "$i" -lt 6 ] && [ "$b" -ge $((div * 1024)) ]; do
            div=$((div * 1024)); i=$((i + 1))
        done
        t=$(( (b * 10 + div / 2) / div ))
        if [ "$t" -ge 10240 ] && [ "$i" -lt 6 ]; then
            div=$((div * 1024)); i=$((i + 1)); t=$(( (b * 10 + div / 2) / div ))
        fi
        if [ "$i" -eq 0 ]; then
            DK_H="${b}B"
        elif [ $((t % 10)) -eq 0 ]; then
            DK_H="$((t / 10))${units:i:1}"
        else
            DK_H="$((t / 10)).$((t % 10))${units:i:1}"
        fi
    }

    # Percentage string ("8.97") to DK_P (rounded integer) and DK_PH (hundredths)
    _dk_pct() {
        local v=${1:-} w f
        DK_P=""; DK_PH=""
        [[ $v =~ ^([0-9]+)([.,]([0-9]+))?$ ]] || return 0
        w=${BASH_REMATCH[1]}; f="${BASH_REMATCH[3]:-}00"; f=${f:0:2}
        DK_PH=$((10#$w * 100 + 10#$f)); DK_P=$(( (DK_PH + 50) / 100 ))
    }

    # First numeric value of a key in a JSON string; result in DK_J
    _dk_jnum() {
        local re="\"$2\": ?([0-9]+)"
        DK_J=""
        [[ $1 =~ $re ]] && DK_J=${BASH_REMATCH[1]}
        return 0
    }

    # Table rows. mode: u = colour the bar by fullness, n = neutral (allocation, not fullness)
    local -a R_depth=() R_label=() R_size=() R_type=() R_fs=() R_mnt=() R_used=() R_avail=() R_pct=() R_mode=() R_info=()
    local R_n=0 R_maxd=0
    # _dk_row depth label size type fstype mountpoint used avail pct mode info
    _dk_row() {
        R_depth[R_n]=$1; R_label[R_n]=$2; R_size[R_n]=$3; R_type[R_n]=$4; R_fs[R_n]=$5; R_mnt[R_n]=$6
        R_used[R_n]=$7; R_avail[R_n]=$8; R_pct[R_n]=$9; R_mode[R_n]=${10}; R_info[R_n]=${11}
        [ "$1" -gt "$R_maxd" ] && R_maxd=$1
        R_n=$((R_n + 1))
    }

    local i j k d m line kname name label prefix od ed epar hide
    local src mnt fst rest dev kb used avail pct vg info mode size member

    # Mount table: filesystem types, root filesystem, network mounts
    local -A M_fstype=()
    local -a N_src=() N_mnt=() N_fs=()
    local n_net=0 root_src="" root_fs=""
    if [ -r /proc/mounts ]; then
        while read -r src mnt fst rest; do
            [ -n "$mnt" ] || continue
            [[ $mnt == *\\* ]] && mnt=$(printf '%b' "$mnt")
            [[ $src == *\\* ]] && src=$(printf '%b' "$src")
            M_fstype[$mnt]=$fst
            if [ "$mnt" = "/" ]; then root_src=$src; root_fs=$fst; fi
            case "$fst" in
                nfs|nfs4|cifs|smb3|smbfs|ceph|fuse.ceph|glusterfs|fuse.glusterfs|fuse.sshfs|lustre|beegfs|gpfs|davfs|fuse.davfs2)
                    N_src[n_net]=$src; N_mnt[n_net]=$mnt; N_fs[n_net]=$fst; n_net=$((n_net + 1)) ;;
            esac
        done < /proc/mounts
    fi

    # Usage of local filesystems, keyed by mountpoint
    local -A U_size=() U_used=() U_avail=() U_pct=()
    local -a D_dev=() D_mnt=()
    local n_df=0
    while read -r dev kb used avail pct mnt; do
        [ -n "$mnt" ] || continue
        [[ $kb =~ ^[0-9]+$ && $used =~ ^[0-9]+$ && $avail =~ ^[0-9]+$ && $pct =~ ^[0-9]+%$ ]] || continue
        [ "$kb" -gt 0 ] || continue
        _dk_human $((kb * 1024)); U_size[$mnt]=$DK_H
        _dk_human $((used * 1024)); U_used[$mnt]=$DK_H
        _dk_human $((avail * 1024)); U_avail[$mnt]=$DK_H
        U_pct[$mnt]=${pct%\%}
        D_dev[n_df]=$dev; D_mnt[n_df]=$mnt; n_df=$((n_df + 1))
    done < <(df -Pkl 2>/dev/null)

    # Block device properties, keyed by kernel name
    local -A B_size=() B_type=() B_fs=() B_label=() B_mnt=()
    local re_pairs='KNAME="([^"]*)" SIZE="([^"]*)" TYPE="([^"]*)" FSTYPE="([^"]*)" LABEL="([^"]*)" MOUNTPOINT="([^"]*)"'
    # Excluded majors: 1 = RAM disks, 7 = loop devices, 11 = optical drives
    if command -v lsblk >/dev/null 2>&1; then
        while IFS= read -r line; do
            [[ $line =~ $re_pairs ]] || continue
            kname=${BASH_REMATCH[1]}
            [ -n "$kname" ] || continue
            B_size[$kname]=${BASH_REMATCH[2]}; B_type[$kname]=${BASH_REMATCH[3]}
            B_fs[$kname]=${BASH_REMATCH[4]}; B_label[$kname]=${BASH_REMATCH[5]}
            mnt=${BASH_REMATCH[6]}
            [[ $mnt == *\\x* ]] && mnt=$(printf '%b' "$mnt")
            B_mnt[$kname]=$mnt
        done < <(lsblk -e 1,7,11 -Pno KNAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT 2>/dev/null)
    fi

    # LVM physical volume -> volume group
    local -A PV_vg=()
    if command -v pvs >/dev/null 2>&1; then
        while read -r dev vg; do
            [ -n "$dev" ] && [ -n "$vg" ] || continue
            kname=$(readlink -f "$dev" 2>/dev/null); kname=${kname##*/}
            [ -n "$kname" ] && PV_vg[$kname]=$vg
        done < <(LC_ALL=C pvs --noheadings -o pv_name,vg_name 2>/dev/null)
    fi

    # Ceph OSD devices -> readable names (the device mapper names are ~100 characters)
    local -A OSD_name=()
    local f id suffix
    # Package-based layout (osd/ceph-N) and cephadm layout (<fsid>/osd.N)
    for f in /var/lib/ceph/osd/*/block /var/lib/ceph/osd/*/block.db /var/lib/ceph/osd/*/block.wal \
             /var/lib/ceph/*/osd.*/block /var/lib/ceph/*/osd.*/block.db /var/lib/ceph/*/osd.*/block.wal; do
        [ -e "$f" ] || continue
        id=${f%/*}; id=${id##*/}; id=${id##*[-.]}
        suffix=${f##*/block}; suffix=${suffix/./-}
        kname=$(readlink -f "$f" 2>/dev/null); kname=${kname##*/}
        [ -n "$kname" ] && OSD_name[$kname]="ceph-osd.${id}${suffix}"
    done

    # ZFS pools (fetched early: mounted datasets are represented by their pool row)
    local zp_out="" n_zpool=0
    if command -v zpool >/dev/null 2>&1; then
        zp_out=$(zpool list -H -p -o name,size,allocated,free,capacity,health,fragmentation 2>/dev/null) || zp_out=""
        [ -n "$zp_out" ] || zp_out=$(zpool list -H -o name,size,allocated,free,capacity,health 2>/dev/null) || zp_out=""
    fi

    # Block device tree
    # lsblk draws the hierarchy; it is re-drawn here so LVM internals (thin pool/RAID
    # sub-volumes) and repeated subtrees can be dropped without breaking the tree
    local -a T_od=() T_name=() T_kn=() T_sub=() agg=()
    local n_t=0 tree_set='[! |`-]*'
    if command -v lsblk >/dev/null 2>&1; then
        while IFS= read -r line; do
            line=${line%"${line##*[! ]}"}
            [[ $line == *" "* ]] || continue
            kname=${line##* }
            name=${line% *}; name=${name%"${name##*[! ]}"}
            # shellcheck disable=SC2295  # tree_set is a glob pattern, not a literal string
            prefix=${name%%$tree_set}
            T_od[n_t]=$(( ${#prefix} / 2 )); T_name[n_t]=${name#"$prefix"}; T_kn[n_t]=$kname
            n_t=$((n_t + 1))
        done < <(lsblk -e 1,7,11 -ino NAME,KNAME 2>/dev/null)
    fi

    # Does a device or anything stacked on it carry a mountpoint? (never hide those)
    for ((i = n_t - 1; i >= 0; i--)); do
        d=${T_od[i]}; m=0
        [ -n "${B_mnt[${T_kn[i]}]:-}" ] && m=1
        [ "${agg[d + 1]:-0}" = 1 ] && m=1
        agg[d + 1]=0
        T_sub[i]=$m
        [ "$m" = 1 ] && agg[d]=1
    done

    local -A SEEN=() FIRST_PAR=() HID=() SHOWN=()
    local -a C_ed=() C_par=()
    local skip_below=-1 hidden=0 md_deg md_act
    local -A POOLDEV=()
    local re_guest='-(vm|base)--[0-9]+--(disk|cloudinit|state)'
    local re_uuid='^(.*[0-9a-f]{8})-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(.*)$'
    local re_ceph='^ceph--[0-9a-f-]+-osd--(block|db|wal)--([0-9a-f]{8})'
    for ((i = 0; i < n_t; i++)); do
        od=${T_od[i]}; name=${T_name[i]}; kname=${T_kn[i]}
        if [ "$skip_below" -ge 0 ]; then
            [ "$od" -gt "$skip_below" ] && continue
            skip_below=-1
        fi
        if [ "$od" -eq 0 ]; then
            ed=0; epar=""
        else
            ed=${C_ed[od - 1]:-0}; epar=${C_par[od - 1]:-}
        fi

        # LVM internal sub-volumes: drop the row, attach its children to the parent
        if [[ $kname == dm-* ]]; then
            case "$name" in
                *-tpool)
                    # The pool's own placeholder device hangs below it; the pool is
                    # reported with its volume group instead
                    POOLDEV[${name%-tpool}]=1
                    C_ed[od]=$ed; C_par[od]=$epar
                    continue ;;
                *_tmeta|*_tdata|*_rimage_[0-9]*|*_rmeta_[0-9]*|*_mimage_[0-9]*|*_mlog|*_cdata|*_cmeta|*_corig|*_wcorig|*_vdata|*_imeta|*_iorig)
                    C_ed[od]=$ed; C_par[od]=$epar
                    continue ;;
            esac
            if [ -n "${POOLDEV[$name]:-}" ]; then skip_below=$od; continue; fi
        fi

        # Guest volumes (zvols, RBD/NBD images, Proxmox VM disks) only clutter the overview
        if [ "$detail" = false ] && [ "${T_sub[i]}" = 0 ]; then
            hide=false
            case "$kname" in
                zd[0-9]*|rbd[0-9]*|nbd[0-9]*) hide=true ;;
                dm-*) [[ $name =~ $re_guest ]] && hide=true ;;
            esac
            if [ "$hide" = true ]; then
                if [ -z "${HID[$kname]:-}" ]; then HID[$kname]=1; hidden=$((hidden + 1)); fi
                skip_below=$od
                continue
            fi
        fi

        label=$name
        if [[ $kname == dm-* ]]; then
            if [ -n "${OSD_name[$kname]:-}" ]; then
                label=${OSD_name[$kname]}
            elif [[ $name =~ $re_ceph ]]; then
                label="ceph-osd-${BASH_REMATCH[1]}-${BASH_REMATCH[2]}"
            elif [ "$detail" = false ] && [[ $name =~ $re_uuid ]]; then
                label="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"    # luks-<uuid> and friends
            fi
        fi

        # Devices reachable through several parents (RAID members, multipath, thin pools)
        if [ -n "${SEEN[$kname]:-}" ]; then
            if [ "${FIRST_PAR[$kname]:-}" != "$epar" ]; then
                _dk_row "$ed" "$label" "" "${B_type[$kname]:-}" "" "" "" "" "" "" "(shown above)"
            fi
            skip_below=$od
            continue
        fi
        SEEN[$kname]=1; FIRST_PAR[$kname]=$epar
        C_ed[od]=$((ed + 1)); C_par[od]=$kname

        fst=${B_fs[$kname]:-}; mnt=${B_mnt[$kname]:-}
        info=""; used=""; avail=""; pct=""; mode=""
        # Members of a volume group / pool say so in the mountpoint column, like [SWAP]
        member=""
        case "$fst" in
            LVM2_member)
                vg=${PV_vg[$kname]:-}
                case "$vg" in ""|ceph-*) ;; *) member="[VG $vg]" ;; esac ;;
            zfs_member)
                [ -n "${B_label[$kname]:-}" ] && member="[zpool ${B_label[$kname]}]" ;;
        esac
        if [[ $kname != dm-* ]] && [ -n "${OSD_name[$kname]:-}" ]; then
            member="[${OSD_name[$kname]}]"
        fi
        if [ -r "/sys/block/$kname/md/degraded" ]; then
            md_deg=0; md_act=idle
            read -r md_deg < "/sys/block/$kname/md/degraded" 2>/dev/null
            [ -r "/sys/block/$kname/md/sync_action" ] && read -r md_act < "/sys/block/$kname/md/sync_action" 2>/dev/null
            if [ "${md_deg:-0}" != "0" ]; then
                info="${RED}DEGRADED${NC}"
            elif [ -n "${md_act:-}" ] && [ "$md_act" != "idle" ]; then
                info="${YELLOW}${md_act}${NC}"
            else
                info="${GREEN}clean${NC}"
            fi
        fi
        if [ -n "$mnt" ]; then
            SHOWN[$mnt]=1
            # df lists a device once; lsblk may name another of its mountpoints (btrfs
            # subvolumes, bind mounts), so ask df about that mountpoint directly
            if [ -z "${U_pct[$mnt]:-}" ] && [[ $mnt == /* ]]; then
                while read -r dev kb used avail pct rest; do
                    [[ $kb =~ ^[0-9]+$ && $used =~ ^[0-9]+$ && $avail =~ ^[0-9]+$ && $pct =~ ^[0-9]+%$ ]] || continue
                    [ "$kb" -gt 0 ] || continue
                    _dk_human $((kb * 1024)); U_size[$mnt]=$DK_H
                    _dk_human $((used * 1024)); U_used[$mnt]=$DK_H
                    _dk_human $((avail * 1024)); U_avail[$mnt]=$DK_H
                    U_pct[$mnt]=${pct%\%}
                done < <(df -Pk "$mnt" 2>/dev/null)
                used=""; avail=""; pct=""
            fi
            if [ -n "${U_pct[$mnt]:-}" ]; then
                used=${U_used[$mnt]}; avail=${U_avail[$mnt]}; pct=${U_pct[$mnt]}; mode=u
            fi
        fi
        _dk_row "$ed" "$label" "${B_size[$kname]:-}" "${B_type[$kname]:-}" "$fst" "${mnt:-$member}" "$used" "$avail" "$pct" "$mode" "$info"
    done

    # Local filesystems that are not on a listed block device (containers, loop images)
    for ((i = 0; i < n_df; i++)); do
        mnt=${D_mnt[i]}; dev=${D_dev[i]}
        [ -z "${SHOWN[$mnt]:-}" ] || continue
        fst=${M_fstype[$mnt]:-}
        case "$fst" in
            ext2|ext3|ext4|xfs|btrfs|vfat|exfat|ntfs|ntfs3|fuseblk|f2fs|jfs|reiserfs|bcachefs|ocfs2|gfs2) ;;
            zfs) [ -z "$zp_out" ] || continue ;;
            *) continue ;;
        esac
        if [[ $dev == /dev/* ]]; then
            kname=$(readlink -f "$dev" 2>/dev/null); kname=${kname##*/}
            [ -n "$kname" ] && [ -n "${B_type[$kname]:-}" ] && continue
        fi
        label=${dev#/dev/mapper/}; label=${label#/dev/}
        _dk_row 0 "$label" "${U_size[$mnt]}" "fs" "$fst" "$mnt" "${U_used[$mnt]}" "${U_avail[$mnt]}" "${U_pct[$mnt]}" "u" ""
    done

    # LVM volume groups (free space) and thin pools
    if command -v vgs >/dev/null 2>&1; then
        local -a L_vg=() L_lv=() L_attr=() L_size=() L_data=() L_meta=() L_pool=()
        local n_lv=0 lv attr data meta pool vsize vfree lvc pvc n_thin
        while IFS= read -r line; do
            line=${line// /}
            IFS='|' read -r vg lv attr size data meta pool <<< "$line"
            [ -n "$vg" ] && [ -n "$lv" ] || continue
            L_vg[n_lv]=$vg; L_lv[n_lv]=$lv; L_attr[n_lv]=$attr; L_size[n_lv]=$size
            L_data[n_lv]=$data; L_meta[n_lv]=$meta; L_pool[n_lv]=$pool
            n_lv=$((n_lv + 1))
        done < <(LC_ALL=C lvs --noheadings --units b --nosuffix --separator '|' \
                    -o vg_name,lv_name,lv_attr,lv_size,data_percent,metadata_percent,pool_lv 2>/dev/null)

        while read -r vg vsize vfree lvc pvc; do
            [ -n "$vg" ] || continue
            [[ $vg == ceph-* ]] && continue    # one single-LV group per OSD, covered by the Ceph row
            [[ $vsize =~ ^[0-9]+$ && $vfree =~ ^[0-9]+$ ]] || continue
            [ "$vsize" -gt 0 ] || continue
            pct=0
            [ "$vsize" -gt 1024 ] && pct=$(( ((vsize - vfree) / 1024 * 100 + vsize / 2048) / (vsize / 1024) ))
            _dk_human "$vsize"; size=$DK_H
            _dk_human $((vsize - vfree)); used=$DK_H
            _dk_human "$vfree"; avail=$DK_H
            if [ "$vfree" -gt 0 ]; then info="$avail unallocated"; else info="fully allocated"; fi
            [ "$detail" = true ] && info+=", LVs: ${lvc:-?}, PVs: ${pvc:-?}"
            _dk_row 0 "$vg" "$size" "vg" "" "" "$used" "$avail" "$pct" "n" "$info"

            for ((i = 0; i < n_lv; i++)); do
                [ "${L_vg[i]}" = "$vg" ] || continue
                [[ ${L_attr[i]} == t* ]] || continue
                [[ ${L_size[i]} =~ ^[0-9]+$ ]] || continue
                n_thin=0
                for ((j = 0; j < n_lv; j++)); do
                    [ "${L_vg[j]}" = "$vg" ] && [ "${L_pool[j]}" = "${L_lv[i]}" ] && [[ ${L_attr[j]} == V* ]] && n_thin=$((n_thin + 1))
                done
                _dk_human "${L_size[i]}"; size=$DK_H
                used=""; avail=""
                _dk_pct "${L_data[i]}"; pct=$DK_P
                if [ -n "$DK_PH" ]; then
                    _dk_human $(( L_size[i] / 10000 * DK_PH )); used=$DK_H
                    _dk_human $(( L_size[i] - L_size[i] / 10000 * DK_PH )); avail=$DK_H
                fi
                info="thin LVs: $n_thin"
                _dk_pct "${L_meta[i]}"
                if [ -n "$DK_P" ]; then
                    if [ "$DK_P" -gt 75 ]; then
                        info="${RED}metadata ${L_meta[i]}%${NC}, $info"
                    else
                        info="metadata ${L_meta[i]}%, $info"
                    fi
                fi
                _dk_row 1 "${L_lv[i]}" "$size" "tpool" "" "" "$used" "$avail" "$pct" "u" "$info"

                [ "$detail" = true ] || continue
                for ((j = 0; j < n_lv; j++)); do
                    [ "${L_vg[j]}" = "$vg" ] && [ "${L_pool[j]}" = "${L_lv[i]}" ] && [[ ${L_attr[j]} == V* ]] || continue
                    _dk_human "${L_size[j]}"; size=$DK_H
                    used=""
                    _dk_pct "${L_data[j]}"; pct=$DK_P
                    if [ -n "$DK_PH" ] && [[ ${L_size[j]} =~ ^[0-9]+$ ]]; then
                        _dk_human $(( L_size[j] / 10000 * DK_PH )); used=$DK_H
                    fi
                    _dk_row 2 "${L_lv[j]}" "$size" "thin" "" "" "$used" "" "$pct" "n" ""
                done
            done
        done < <(LC_ALL=C vgs --noheadings --units b --nosuffix -o vg_name,vg_size,vg_free,lv_count,pv_count 2>/dev/null)
    fi

    # ZFS pools: capacity, health, fragmentation
    if [ -n "$zp_out" ]; then
        local -a Z_name=() Z_type=() Z_used=() Z_avail=() Z_mnt=() Z_vol=()
        local n_z=0 zn zt zu za zm zv pool psize palloc pfree pcap phealth pfrag n_ds n_zv pavail
        while IFS=$'\t' read -r zn zt zu za zm zv; do
            [ -n "$zn" ] || continue
            Z_name[n_z]=$zn; Z_type[n_z]=$zt; Z_used[n_z]=$zu; Z_avail[n_z]=$za; Z_mnt[n_z]=$zm; Z_vol[n_z]=$zv
            n_z=$((n_z + 1))
        done < <(zfs list -H -p -t filesystem,volume -o name,type,used,available,mountpoint,volsize 2>/dev/null)

        while IFS=$'\t' read -r pool psize palloc pfree pcap phealth pfrag; do
            [ -n "$pool" ] || continue
            n_zpool=$((n_zpool + 1))
            n_ds=0; n_zv=0
            for ((i = 0; i < n_z; i++)); do
                [[ ${Z_name[i]} == "$pool"/* ]] || continue
                if [ "${Z_type[i]}" = "volume" ]; then n_zv=$((n_zv + 1)); else n_ds=$((n_ds + 1)); fi
            done
            _dk_human "$psize"; size=${DK_H:-$psize}
            _dk_human "$palloc"; used=${DK_H:-$palloc}
            _dk_human "$pfree"; avail=${DK_H:-$pfree}
            pct=${pcap%\%}; [[ $pct =~ ^[0-9]+$ ]] || pct=""
            if [ "$phealth" = "ONLINE" ]; then info="${GREEN}${phealth}${NC}"; else info="${RED}${phealth}${NC}"; fi
            pfrag=${pfrag:-}; pfrag=${pfrag%\%}
            if [[ $pfrag =~ ^[0-9]+$ ]]; then
                if [ "$detail" = true ] || [ "$pfrag" -ge 50 ]; then info+=", frag ${pfrag}%"; fi
            fi
            [ "$n_ds" -gt 0 ] && info+=", datasets: $n_ds"
            [ "$n_zv" -gt 0 ] && info+=", zvols: $n_zv"
            _dk_row 0 "$pool" "$size" "zpool" "zfs" "" "$used" "$avail" "$pct" "u" "$info"

            # Datasets are listed in debug/full mode; otherwise only the one holding /.
            # They share the pool's free space, so AVAIL and a bar are only shown for
            # the ones limited by a quota or reservation
            pavail=""
            for ((i = 0; i < n_z; i++)); do
                if [ "${Z_name[i]}" = "$pool" ]; then pavail=${Z_avail[i]}; break; fi
            done
            for ((i = 0; i < n_z; i++)); do
                [[ ${Z_name[i]} == "$pool"/* ]] || continue
                if [ "$detail" = false ]; then
                    [ "$root_fs" = "zfs" ] && [ "${Z_name[i]}" = "$root_src" ] || continue
                fi
                size=""; mnt=""; avail=""; pct=""; mode=""
                [[ ${Z_mnt[i]} == /* ]] && mnt=${Z_mnt[i]}
                _dk_human "${Z_used[i]}"; used=${DK_H:-${Z_used[i]}}
                if [ "${Z_type[i]}" = "volume" ]; then
                    _dk_human "${Z_vol[i]}"; size=$DK_H
                    _dk_row 1 "${Z_name[i]#"$pool"/}" "$size" "zvol" "" "" "$used" "" "" "" ""
                else
                    if [ "${Z_avail[i]}" != "$pavail" ] && [[ ${Z_used[i]} =~ ^[0-9]+$ && ${Z_avail[i]} =~ ^[0-9]+$ ]]; then
                        _dk_human "${Z_avail[i]}"; avail=$DK_H
                        d=$(( (Z_used[i] + Z_avail[i]) / 1024 ))
                        if [ "$d" -gt 0 ]; then pct=$(( (Z_used[i] / 1024 * 100 + d - 1) / d )); mode=u; fi
                    fi
                    _dk_row 1 "${Z_name[i]#"$pool"/}" "" "zfs" "" "$mnt" "$used" "$avail" "$pct" "$mode" ""
                fi
            done
        done <<< "$zp_out"
    fi

    # Ceph cluster: raw capacity and health
    local ceph_ok=false
    if command -v ceph >/dev/null 2>&1 && [ -e /etc/ceph/ceph.conf ]; then
        local cj ct cu ca c_osd c_up c_in c_pools c_health
        cj=$(_dk_timed 20 ceph --connect-timeout 10 status --format json 2>/dev/null) || cj=""
        if [ -n "$cj" ]; then
            ceph_ok=true
            _dk_jnum "$cj" bytes_total; ct=$DK_J
            _dk_jnum "$cj" bytes_used; cu=$DK_J
            _dk_jnum "$cj" bytes_avail; ca=$DK_J
            _dk_jnum "$cj" num_osds; c_osd=$DK_J
            _dk_jnum "$cj" num_up_osds; c_up=$DK_J
            _dk_jnum "$cj" num_in_osds; c_in=$DK_J
            _dk_jnum "$cj" num_pools; c_pools=$DK_J
            c_health=""
            local re_health='status": ?"(HEALTH_[A-Z]+)"'
            [[ $cj =~ $re_health ]] && c_health=${BASH_REMATCH[1]}
            case "$c_health" in
                HEALTH_OK) info="${GREEN}${c_health}${NC}" ;;
                HEALTH_WARN) info="${YELLOW}${c_health}${NC}" ;;
                "") info="${YELLOW}health unknown${NC}" ;;
                *) info="${RED}${c_health}${NC}" ;;
            esac
            if [ -n "$c_osd" ]; then
                info+=", OSDs: ${c_up:-?}/${c_osd} up"
                [ "${c_in:-$c_osd}" != "$c_osd" ] && info+=", ${c_in} in"
            fi
            [ -n "$c_pools" ] && info+=", pools: $c_pools"
            size=""; used=""; avail=""; pct=""; mode=""
            if [ -n "$ct" ] && [ -n "$cu" ] && [ "$ct" -gt 1024 ]; then
                _dk_human "$ct"; size=$DK_H
                _dk_human "$cu"; used=$DK_H
                _dk_human "${ca:-$((ct - cu))}"; avail=$DK_H
                pct=$(( (cu / 1024 * 100 + ct / 2048) / (ct / 1024) )); mode=u
            fi
            _dk_row 0 "ceph (raw)" "$size" "ceph" "" "" "$used" "$avail" "$pct" "$mode" "$info"
        else
            _dk_row 0 "ceph" "" "ceph" "" "" "" "" "" "" "${YELLOW}status unavailable (no response from cluster)${NC}"
        fi
    fi

    # Network filesystems
    local st bs re_stat='^([0-9]+) ([0-9]+) ([0-9]+) ([0-9]+)$'
    for ((i = 0; i < n_net; i++)); do
        st=$(_dk_timed 5 stat -f -c '%S %b %f %a' "${N_mnt[i]}" 2>/dev/null) || st=""
        if [[ $st =~ $re_stat ]] && [ "${BASH_REMATCH[2]}" -gt 0 ]; then
            bs=${BASH_REMATCH[1]}
            size=$((bs * BASH_REMATCH[2]))
            used=$((bs * (BASH_REMATCH[2] - BASH_REMATCH[3])))
            avail=$((bs * BASH_REMATCH[4]))
            pct=0; d=$(( (used + avail) / 1024 ))
            [ "$d" -gt 0 ] && pct=$(( (used / 1024 * 100 + d - 1) / d ))
            _dk_human "$size"; size=$DK_H
            _dk_human "$used"; used=$DK_H
            _dk_human "$avail"; avail=$DK_H
            _dk_row 0 "${N_src[i]}" "$size" "net" "${N_fs[i]}" "${N_mnt[i]}" "$used" "$avail" "$pct" "u" ""
        else
            _dk_row 0 "${N_src[i]}" "" "net" "${N_fs[i]}" "${N_mnt[i]}" "" "" "" "" "${RED}not responding${NC}"
        fi
    done

    if [ "$R_n" -eq 0 ]; then
        echo "Disks: ${YELLOW}No data available${NC}"
        return 0
    fi

    # Render
    # Tree connectors: a row is the last child when no later row sits at its depth
    # before the tree returns to a shallower one
    local -a R_pre=() R_last=() later=() open=()
    for ((i = R_n - 1; i >= 0; i--)); do
        d=${R_depth[i]}
        if [ -n "${later[d]:-}" ]; then R_last[i]=0; else R_last[i]=1; fi
        later[d]=1
        for ((k = d + 1; k <= R_maxd; k++)); do later[k]=""; done
    done
    for ((i = 0; i < R_n; i++)); do
        d=${R_depth[i]}; prefix=""
        if [ "$d" -gt 0 ]; then
            for ((k = 1; k < d; k++)); do
                if [ "${open[k]:-0}" = 1 ]; then prefix+="| "; else prefix+="  "; fi
            done
            if [ "${R_last[i]}" = 1 ]; then prefix+='`-'; open[d]=0; else prefix+="|-"; open[d]=1; fi
        fi
        R_pre[i]=$prefix
    done

    # Column widths. Padding is computed by hand: printf pads by bytes, which shifts
    # every row containing multi-byte tree characters
    local w_name=4 w_size=4 w_type=4 w_fs=6 w_mnt=10 w_used=4 w_avail=5
    for ((i = 0; i < R_n; i++)); do
        k=$(( name_max - ${#R_pre[i]} ))
        [ "$k" -lt 8 ] && k=8
        [ "${#R_label[i]}" -gt "$k" ] && R_label[i]="${R_label[i]:0:k - 2}.."
        [ "${#R_mnt[i]}" -gt "$mnt_max" ] && R_mnt[i]="${R_mnt[i]:0:mnt_max - 2}.."
        k=$(( ${#R_pre[i]} + ${#R_label[i]} ))
        [ "$k" -gt "$w_name" ] && w_name=$k
        [ "${#R_size[i]}" -gt "$w_size" ] && w_size=${#R_size[i]}
        [ "${#R_type[i]}" -gt "$w_type" ] && w_type=${#R_type[i]}
        [ "${#R_fs[i]}" -gt "$w_fs" ] && w_fs=${#R_fs[i]}
        [ "${#R_mnt[i]}" -gt "$w_mnt" ] && w_mnt=${#R_mnt[i]}
        [ "${#R_used[i]}" -gt "$w_used" ] && w_used=${#R_used[i]}
        [ "${#R_avail[i]}" -gt "$w_avail" ] && w_avail=${#R_avail[i]}
    done

    # _dk_cell text width [r]: pad to width (r = right-aligned); result in DK_C
    _dk_cell() {
        local pad=$(( $2 - ${#1} ))
        [ "$pad" -lt 0 ] && pad=0
        printf -v DK_C '%*s' "$pad" ''
        if [ "${3:-}" = r ]; then DK_C="${DK_C}${1}"; else DK_C="${1}${DK_C}"; fi
    }

    local out c_name c_size c_type c_fs c_mnt c_used c_avail usage color filled bar
    local bar_full bar_empty usage_blank t_mid='|-' t_end='`-' t_bar='| ' utf8=false
    # Line-drawing characters only where the locale can show them (same rule as lsblk)
    case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) utf8=true ;; esac
    printf -v bar_full '%*s' "$bar_width" ''; bar_full=${bar_full// /=}
    printf -v bar_empty '%*s' "$bar_width" ''
    printf -v usage_blank '%*s' $((bar_width + 7)) ''

    _dk_cell "NAME" "$w_name"; c_name=$DK_C
    _dk_cell "SIZE" "$w_size" r; c_size=$DK_C
    _dk_cell "TYPE" "$w_type"; c_type=$DK_C
    _dk_cell "FSTYPE" "$w_fs"; c_fs=$DK_C
    _dk_cell "MOUNTPOINT" "$w_mnt"; c_mnt=$DK_C
    _dk_cell "USED" "$w_used" r; c_used=$DK_C
    _dk_cell "AVAIL" "$w_avail" r; c_avail=$DK_C
    printf '%s\n' "${BLUE}$c_name  $c_size  $c_type  $c_fs  $c_mnt  $c_used  $c_avail  USE%${NC}"

    for ((i = 0; i < R_n; i++)); do
        _dk_cell "${R_pre[i]}${R_label[i]}" "$w_name"; c_name=${DK_C#"${R_pre[i]}"}
        prefix=${R_pre[i]}
        if [ "$utf8" = true ]; then
            prefix=${prefix//"$t_mid"/├─}; prefix=${prefix//"$t_end"/└─}; prefix=${prefix//"$t_bar"/│ }
        fi
        c_name="${prefix}${c_name}"
        _dk_cell "${R_size[i]}" "$w_size" r; c_size=$DK_C
        _dk_cell "${R_type[i]}" "$w_type"; c_type=$DK_C
        _dk_cell "${R_fs[i]}" "$w_fs"; c_fs=$DK_C
        _dk_cell "${R_mnt[i]}" "$w_mnt"; c_mnt=$DK_C
        _dk_cell "${R_used[i]}" "$w_used" r; c_used=$DK_C
        _dk_cell "${R_avail[i]}" "$w_avail" r; c_avail=$DK_C

        usage=$usage_blank
        pct=${R_pct[i]}
        if [[ $pct =~ ^[0-9]+$ ]]; then
            filled=$(( (pct + 5) * bar_width / 100 ))
            [ "$filled" -gt "$bar_width" ] && filled=$bar_width
            bar="${bar_full:0:filled}${bar_empty:0:bar_width - filled}"
            if [ "${R_mode[i]}" = "n" ]; then
                color=$BLUE
            elif [ "$pct" -gt 75 ]; then
                color=$RED
            elif [ "$pct" -gt 50 ]; then
                color=$YELLOW
            else
                color=$GREEN
            fi
            _dk_cell "${pct}%" 4 r
            usage="${DK_C} ${color}[${bar}]${NC}"
        fi

        if [ -z "${R_used[i]}${R_avail[i]}${R_pct[i]}" ]; then
            # Nothing to measure: any note goes straight after the mountpoint column
            out="$c_name  $c_size  $c_type  $c_fs  $c_mnt"
        else
            out="$c_name  $c_size  $c_type  $c_fs  $c_mnt  $c_used  $c_avail  $usage"
        fi
        [ -n "${R_info[i]}" ] && out+="  ${R_info[i]}"
        out=${out%"${out##*[! ]}"}
        printf '%s\n' "$out"
    done

    if [ "$hidden" -gt 0 ]; then
        echo "${BLUE}($hidden guest volume(s) not listed: zvols, RBD images, VM disks - use --full to see them)${NC}"
    fi

    # Extra detail in debug/full mode
    if [ "$detail" = true ]; then
        if [ "$n_zpool" -gt 0 ]; then
            echo
            echo "${BLUE}ZFS pool status:${NC}"
            zpool status -x 2>/dev/null | while IFS= read -r line; do
                echo "  $line"
            done
        fi
        if [ "$ceph_ok" = true ]; then
            echo
            echo "${BLUE}Ceph status:${NC}"
            _dk_timed 20 ceph --connect-timeout 10 status 2>/dev/null | while IFS= read -r line; do
                [ -n "${line// /}" ] && echo "$line"
            done
        fi
        if [ -f /etc/fstab ]; then
            echo
            echo "${BLUE}Configured mounts (/etc/fstab):${NC}"
            grep -v '^#' /etc/fstab | grep -v '^$' | while IFS= read -r line; do
                echo "  $line"
            done
        fi
    fi
    return 0
}

# Check for UPS (Uninterruptible Power Supply) - only on bare metal
check_ups() {
    # Only check on bare metal systems
    local is_vm=false
    if systemd-detect-virt >/dev/null 2>&1 && [[ $(systemd-detect-virt) != none ]]; then
        is_vm=true
    fi
    
    if $is_vm; then
        return 0  # Silent skip on VMs
    fi
    
    local ups_found=false
    local ups_status=""
    local details=()
    
    # Check apcupsd (APC UPS daemon)
    if command -v apcaccess >/dev/null 2>&1; then
        local apc_status
        apc_status=$(apcaccess status 2>/dev/null)
        if [ -n "$apc_status" ]; then
            ups_found=true
            local ups_model
            ups_model=$(echo "$apc_status" | grep "^MODEL" | awk '{$1=""; print $0}' | xargs)
            local battery
            battery=$(echo "$apc_status" | grep "^BCHARGE" | awk '{print $3}')
            local runtime
            runtime=$(echo "$apc_status" | grep "^TIMELEFT" | awk '{print $3}')
            local load
            load=$(echo "$apc_status" | grep "^LOADPCT" | awk '{print $3}')
            
            ups_status="APC: $ups_model"
            [ -n "$battery" ] && ups_status="$ups_status, ${GREEN}Battery: $battery${NC}"
            [ -n "$runtime" ] && ups_status="$ups_status, Runtime: $runtime min"
            [ -n "$load" ] && ups_status="$ups_status, Load: $load"
            
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                details+=("Full APC Status:")
                while IFS= read -r line; do
                    details+=("  $line")
                done <<< "$apc_status"
            fi
        fi
    fi
    
    # Check NUT (Network UPS Tools)
    if [ "$ups_found" = false ] && command -v upsc >/dev/null 2>&1; then
        local nut_ups
        nut_ups=$(upsc -l 2>/dev/null | head -1)
        if [ -n "$nut_ups" ]; then
            ups_found=true
            local nut_status
            nut_status=$(upsc "$nut_ups" 2>/dev/null)
            local ups_mfr
            ups_mfr=$(echo "$nut_status" | grep "^ups.mfr:" | cut -d: -f2- | xargs)
            local ups_model
            ups_model=$(echo "$nut_status" | grep "^ups.model:" | cut -d: -f2- | xargs)
            local battery
            battery=$(echo "$nut_status" | grep "^battery.charge:" | cut -d: -f2- | xargs)
            local runtime
            runtime=$(echo "$nut_status" | grep "^battery.runtime:" | cut -d: -f2- | xargs)
            
            ups_status="NUT: $ups_mfr $ups_model"
            [ -n "$battery" ] && ups_status="$ups_status, ${GREEN}Battery: $battery%${NC}"
            [ -n "$runtime" ] && ups_status="$ups_status, Runtime: $((runtime / 60)) min"
            
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                details+=("Full NUT Status ($nut_ups):")
                while IFS= read -r line; do
                    details+=("  $line")
                done <<< "$nut_status"
            fi
        fi
    fi
    
    # Output
    if [ "$ups_found" = true ]; then
        echo "UPS: $ups_status"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            printf '%s\n' "${details[@]}"
        fi
    elif [ "$DEBUG" = true ]; then
        echo "UPS: ${BLUE}Not detected${NC}"
    fi
}

#────────────────
# NETWORK CHECKS
#────────────────

# Check network interfaces for speed and errors
check_network() {
    local output=""
    local details=()

    local sysdev
    for sysdev in /sys/class/net/*; do
        local state carrier

        [ -h "$sysdev" ] || continue

        # Skip operationally down interfaces
        state="$(< "${sysdev}/operstate")"
        [ "$state" = "down" ] && continue

        # Skip interfaces with no carrier
        carrier="$(< "${sysdev}/carrier")"
        [ "$carrier" != "1" ] && continue

        local nic="${sysdev##*/}"

        local speed mtu address
        for attr in speed mtu address; do
            declare "${attr}=$(< "${sysdev}/${attr}")"
        done

        local rx_errors tx_errors rx_packets rx_bytes tx_packets tx_bytes
        for stat in rx_errors tx_errors rx_packets rx_bytes tx_packets tx_bytes; do
            declare "${stat}=$(< "${sysdev}/statistics/${stat}")"
        done

        local speed_color="${BLUE}"
        case "$speed" in
            -1|'') speed="n/a"; speed_color="${YELLOW}";;
        esac

        local error_color="${GREEN}"
        if [ "$rx_errors" -gt 0 ] || [ "$tx_errors" -gt 0 ]; then
            error_color="${RED}"
        fi

        # Only include physical NICs (eth* or en*) in standard mode
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            local ip_addr ip6_addr
            ip_addr=$(ip -4 -o addr show "$nic" 2>/dev/null | awk '{print $4}' | xargs -n1)
            ip6_addr=$(ip -6 -o addr show "$nic" scope global 2>/dev/null | awk '{print $4}' | xargs -n1)

            echo "NIC: ${nic}"
            
            # Skip speed for loopback
            if [ "$nic" != "lo" ]; then
                echo "  Speed: ${speed_color}${speed}${NC}"
            fi
            
            echo "  RX/TX Errors: ${error_color}${rx_errors}/${tx_errors}${NC}"
            echo "  RX/TX Packets: ${rx_packets}/${tx_packets}"
            echo "  RX/TX Bytes: ${rx_bytes}/${tx_bytes}"
            echo "  MTU: ${mtu}"
            
            # Skip MAC address for loopback or if it's all zeros
            if [ "$nic" != "lo" ] && [ "$address" != "00:00:00:00:00:00" ]; then
                echo "  Address: ${address}"
            fi
            
            echo "  IP: ${ip_addr:-None}"
            echo "  IPv6: ${ip6_addr:-None}"
        elif [[ "$nic" =~ ^eth[0-9]+$ || "$nic" =~ ^e[nm][a-z0-9]+ ]]; then
            echo "NIC: $nic (${speed_color}speed: $speed${NC}, ${error_color}errors: ${rx_errors}/${tx_errors}${NC})"
        fi
    done
}

# Check routing configuration
check_route() {
    local default_gw route_count custom_routes
    
    # Get default gateway
    default_gw=$(ip route show default 2>/dev/null | awk '{print $3; exit}')
    
    # Count total routes
    route_count=$(ip route show 2>/dev/null | wc -l)
    
    # Count non-default routes (excluding link-local and default)
    custom_routes=$(ip route show 2>/dev/null | grep -v "^default" | grep -vc "link-local")
    
    # Check for multiple routing tables
    local has_tables=false
    if [ -f /etc/iproute2/rt_tables ]; then
        local table_count
        table_count=$(grep -v "^#" /etc/iproute2/rt_tables | grep -vc "^$")
        [ "$table_count" -gt 3 ] && has_tables=true  # More than default 3 (local, main, default)
    fi
    
    # Check for policy routing rules
    local rule_count
    rule_count=$(ip rule show 2>/dev/null | wc -l)
    local has_policy_routing=false
    [ "$rule_count" -gt 3 ] && has_policy_routing=true  # More than default 3 rules
    
    # Build output
    local output="Routes: ${route_count} total"
    [ -n "$default_gw" ] && output="$output, ${GREEN}gateway: $default_gw${NC}"
    [ "$custom_routes" -gt 0 ] && output="$output, ${YELLOW}$custom_routes custom${NC}"
    [ "$has_tables" = true ] && output="$output ${YELLOW}[multi-table]${NC}"
    [ "$has_policy_routing" = true ] && output="$output ${YELLOW}[policy routing]${NC}"
    
    echo "$output"
    
    # Debug/Full mode: show full routing info
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Default route(s):"
        ip route show default 2>/dev/null | sed 's/^/  /'
        
        echo "All routes:"
        ip route show 2>/dev/null | sed 's/^/  /'
        
        if [ "$has_policy_routing" = true ]; then
            echo "Policy routing rules:"
            ip rule show 2>/dev/null | sed 's/^/  /'
        fi
        
        if [ "$has_tables" = true ]; then
            echo "Routing tables:"
            grep -v "^#" /etc/iproute2/rt_tables 2>/dev/null | grep -v "^$" | sed 's/^/  /'
            
            # Show non-empty custom tables
            while read -r table_id table_name; do
                [ "$table_id" = "255" ] || [ "$table_id" = "254" ] || [ "$table_id" = "253" ] || [ "$table_id" = "0" ] && continue
                local table_routes
                table_routes=$(ip route show table "$table_name" 2>/dev/null)
                if [ -n "$table_routes" ]; then
                    echo "Table '$table_name' routes:"
                    local route_line
                    while IFS= read -r route_line; do
                        echo "    $route_line"
                    done <<< "$table_routes"
                fi
            done < <(grep -v "^#" /etc/iproute2/rt_tables 2>/dev/null | grep -v "^$")
        fi
    fi
}

# Check DNS configuration
check_dns() {
    local nameservers=()
    local dns_source=""
    
    # Method 1: systemd-resolved (modern Ubuntu, Fedora, etc.)
    if command -v resolvectl >/dev/null 2>&1; then
        local resolved_dns
        resolved_dns=$(resolvectl status 2>/dev/null | grep "DNS Servers:" | awk '{print $3}')
        if [ -n "$resolved_dns" ]; then
            nameservers+=("$resolved_dns")
            dns_source="systemd-resolved"
        fi
    elif command -v systemd-resolve >/dev/null 2>&1; then
        local resolved_dns
        resolved_dns=$(systemd-resolve --status 2>/dev/null | grep "DNS Servers:" | awk '{print $3}')
        if [ -n "$resolved_dns" ]; then
            nameservers+=("$resolved_dns")
            dns_source="systemd-resolved"
        fi
    fi
    
    # Method 2: /etc/resolv.conf (traditional or fallback)
    if [ ${#nameservers[@]} -eq 0 ] && [ -f /etc/resolv.conf ]; then
        while read -r line; do
            if [[ "$line" =~ ^nameserver[[:space:]]+([^[:space:]]+) ]]; then
                nameservers+=("${BASH_REMATCH[1]}")
            fi
        done < /etc/resolv.conf
        
        if [ ${#nameservers[@]} -gt 0 ]; then
            # Check if it's a stub resolver
            if grep -q "127.0.0.53" /etc/resolv.conf 2>/dev/null; then
                dns_source="systemd-resolved (stub)"
            elif grep -q "127.0.0.1" /etc/resolv.conf 2>/dev/null; then
                dns_source="local resolver"
            else
                dns_source="resolv.conf"
            fi
        fi
    fi
    
    # Output
    if [ ${#nameservers[@]} -eq 0 ]; then
        echo "DNS: ${RED}Not configured${NC}"
    else
        local dns_list
        dns_list=$(printf ", %s" "${nameservers[@]}")
        dns_list=${dns_list:2}  # Remove leading ", "
        echo "DNS: ${GREEN}${dns_list}${NC} (${BLUE}${dns_source}${NC})"
        
        # Debug/Full mode: show more details
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            if [ "$dns_source" = "systemd-resolved" ] || [ "$dns_source" = "systemd-resolved (stub)" ]; then
                echo "Resolved status:"
                if command -v resolvectl >/dev/null 2>&1; then
                    resolvectl status 2>/dev/null | sed 's/^/  /'
                elif command -v systemd-resolve >/dev/null 2>&1; then
                    systemd-resolve --status 2>/dev/null | sed 's/^/  /'
                fi
            else
                echo "/etc/resolv.conf contents:"
                cat /etc/resolv.conf 2>/dev/null | sed 's/^/  /'
            fi
        fi
    fi
}

# Check ping latency to a specific host(s) on both IPv4 and IPv6
check_ping() {
    local host="thames.tiger-computing.co.uk"
    local ipv4_result ipv6_result ipv4_avg ipv6_avg
    
    # Test IPv4
    ipv4_result=$(ping -4 -i 0.2 -c 20 "$host" 2>/dev/null | tail -1 || echo "")
    if [ -n "$ipv4_result" ]; then
        ipv4_avg=$(echo "$ipv4_result" | awk -F'/' '{print $5}' | grep -E '^[0-9.]+' || echo "N/A")
    else
        ipv4_avg="FAILED"
    fi
    
    # Test IPv6
    ipv6_result=$(ping -6 -i 0.2 -c 20 "$host" 2>/dev/null | tail -1 || echo "")
    if [ -n "$ipv6_result" ]; then
        ipv6_avg=$(echo "$ipv6_result" | awk -F'/' '{print $5}' | grep -E '^[0-9.]+' || echo "N/A")
    else
        ipv6_avg="FAILED"
    fi
    
    # Output results
    echo -n "Ping: "
    
    # IPv4 status
    if [ "$ipv4_avg" = "FAILED" ]; then
        echo -n "IPv4: ${RED}Failed${NC}"
    elif [ "$ipv4_avg" = "N/A" ]; then
        echo -n "IPv4: ${RED}Error${NC}"
    elif awk "BEGIN {exit !($ipv4_avg < 100)}"; then
        echo -n "IPv4: ${GREEN}OK (${ipv4_avg}ms)${NC}"
    else
        echo -n "IPv4: ${YELLOW}High latency (${ipv4_avg}ms)${NC}"
    fi
    
    echo -n " | "
    
    # IPv6 status
    if [ "$ipv6_avg" = "FAILED" ]; then
        echo -n "IPv6: ${RED}Failed${NC}"
    elif [ "$ipv6_avg" = "N/A" ]; then
        echo -n "IPv6: ${RED}Error${NC}"
    elif awk "BEGIN {exit !($ipv6_avg < 100)}"; then
        echo -n "IPv6: ${GREEN}OK (${ipv6_avg}ms)${NC}"
    else
        echo -n "IPv6: ${YELLOW}High latency (${ipv6_avg}ms)${NC}"
    fi
    
    echo " ($host)"
    
    # Show detailed results in debug/full mode
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Details:"
        if [ "$ipv4_avg" != "FAILED" ]; then
            echo "  IPv4: $ipv4_result"
        else
            echo "  IPv4: ${RED}No response${NC}"
        fi
        if [ "$ipv6_avg" != "FAILED" ]; then
            echo "  IPv6: $ipv6_result"
        else
            echo "  IPv6: ${RED}No response${NC}"
        fi
    fi
}

# Check contents of /etc/hosts file
check_hosts() {
    # Check /etc/hosts
    local hosts_count=0
    local hosts_content=""
    if [ -f /etc/hosts ]; then
        hosts_content=$(grep -vE '^[[:space:]]*(#|$)' /etc/hosts 2>/tmp/hosts_error || echo "")
        hosts_count=$(printf '%s' "$hosts_content" | grep -c '^' || true)
        if [ -s /tmp/hosts_error ]; then
            error=$(cat /tmp/hosts_error)
            rm -f /tmp/hosts_error
            echo "${RED}Hosts: Error accessing /etc/hosts${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}$error${NC}"
            fi
            return
        fi
    fi
    # Check /etc/hosts.allow
    local allow_count=0
    local allow_content=""
    if [ -f /etc/hosts.allow ]; then
        allow_content=$(grep -vE '^[[:space:]]*(#|$)' /etc/hosts.allow 2>/tmp/allow_error || echo "")
        allow_count=$(printf '%s' "$allow_content" | grep -c '^' || true)
        if [ -s /tmp/allow_error ]; then
            error=$(cat /tmp/allow_error)
            rm -f /tmp/allow_error
            echo "${RED}Hosts: Error accessing /etc/hosts.allow${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}$error${NC}"
            fi
            return
        fi
    fi
    # Check /etc/hosts.deny
    local deny_count=0
    local deny_content=""
    if [ -f /etc/hosts.deny ]; then
        deny_content=$(grep -vE '^[[:space:]]*(#|$)' /etc/hosts.deny 2>/tmp/deny_error || echo "")
        deny_count=$(printf '%s' "$deny_content" | grep -c '^' || true)
        if [ -s /tmp/deny_error ]; then
            error=$(cat /tmp/deny_error)
            rm -f /tmp/deny_error
            echo "${RED}Hosts: Error accessing /etc/hosts.deny${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}$error${NC}"
            fi
            return
        fi
    fi
    # Standard mode output
    if [ "$hosts_count" -gt 0 ]; then
        echo "Hosts: ${BLUE}$hosts_count configured entries${NC} (hosts.allow: ${BLUE}$allow_count rules${NC}, hosts.deny: ${BLUE}$deny_count rules${NC})"
    else
        echo "${RED}Hosts: None configured${NC} (hosts.allow: ${BLUE}$allow_count rules${NC}, hosts.deny: ${BLUE}$deny_count rules${NC})"
    fi
    # Full or debug mode output
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Details:"
        if [ "$hosts_count" -gt 0 ]; then
            echo "/etc/hosts:"
            printf '%s' "$hosts_content" | while IFS= read -r line; do
                echo "  $line"
            done
        else
            echo "${RED}/etc/hosts is empty or not found${NC}"
        fi
        if [ "$allow_count" -gt 0 ]; then
            echo "/etc/hosts.allow:"
            printf '%s' "$allow_content" | while IFS= read -r line; do
                echo "  $line"
            done
        else
            echo "${BLUE}/etc/hosts.allow is empty or not found${NC}"
        fi
        if [ "$deny_count" -gt 0 ]; then
            echo "/etc/hosts.deny:"
            printf '%s' "$deny_content" | while IFS= read -r line; do
                echo "  $line"
            done
        else
            echo "${BLUE}/etc/hosts.deny is empty or not found${NC}"
        fi
    fi
}

#────────────────────────
# SOFTWARE STACK CHECKS
#────────────────────────

# Check for installed panels
check_panels() {
    local panels=()
    [ -d "/usr/local/psa" ] && panels+=("Plesk")
    [ -d "/usr/local/cpanel" ] && panels+=("cPanel")
    [ -d "/usr/local/directadmin" ] && panels+=("DirectAdmin")
    [ -d "/usr/local/CyberCP" ] || command -v cyberpanel >/dev/null 2>&1 && panels+=("CyberPanel")
    [ -d "/www/server/panel" ] && panels+=("aaPanel")
    [ -d "/usr/local/hestia" ] && panels+=("HestiaCP")
    [ -d "/usr/local/vesta" ] && panels+=("VestaCP")
    [ -d "/etc/webmin" ] || command -v webmin >/dev/null 2>&1 && panels+=("Webmin")
    [ -d "/etc/virtualmin-license" ] || [ -d "/usr/share/virtualmin" ] && panels+=("Virtualmin")
    [ -d "/usr/local/ispconfig" ] && panels+=("ISPConfig")
    [ -d "/usr/local/cwpsrv" ] && panels+=("CentOS Web Panel")
    [ -d "/usr/local/mgr5" ] && panels+=("ISPmanager")
    [ -d "/usr/local/interworx" ] && panels+=("InterWorx")
    [ -d "/usr/local/webuzo" ] && panels+=("Webuzo")
    [ -d "/opt/fastpanel" ] && panels+=("FastPanel")
    [ -d "/var/www/froxlor" ] && panels+=("Froxlor")
    [ -d "/var/lib/ajenti" ] || command -v ajenti >/dev/null 2>&1 && panels+=("Ajenti")
    [ -d "/home/forge" ] && [ -f "/home/forge/.forge" ] && panels+=("Laravel Forge")
    [ -f "/root/.ploi" ] && panels+=("Ploi")
    [ -d "/var/local/enhance" ] && panels+=("Enhance")
    [ -d "/usr/local/openpanel" ] && panels+=("OpenPanel")
    [ -d "/usr/local/panel" ] && panels+=("CloudPanel")
    [ -d "/usr/local/hpanel" ] && panels+=("hPanel")
    [ -d "/RunCloud" ] || systemctl is-active runcloud-agent >/dev/null 2>&1 && panels+=("RunCloud")
    [ -d "/usr/local/gridpane" ] || systemctl is-active gp-agent >/dev/null 2>&1 && panels+=("GridPane")
    [ -d "/opt/serverpilot" ] || [ -d "/opt/sp" ] && panels+=("ServerPilot")
    [ -d "/home/moss" ] || systemctl is-active moss >/dev/null 2>&1 && panels+=("Moss.sh")
    systemctl is-active cleavr >/dev/null 2>&1 && panels+=("Cleavr")
    [ -f "/opt/spinupwp/spinupwp" ] || systemctl is-active spinupwp >/dev/null 2>&1 && panels+=("SpinupWP")
    
    if [ "${#panels[@]}" -gt 0 ]; then
        echo "Hosting Panels: ${RED}${panels[*]}${NC}"
    else
        echo "Hosting Panels: ${GREEN}None${NC}"
    fi
}

# Check for installed hypervisors
check_hypervisors() {
    local hyper=()
    [ -f "/etc/pve/.version" ] && hyper+=("Proxmox")
    [ -f "/usr/local/bin/truenas" ] || [ -d "/data/zfs" ] && hyper+=("TrueNAS")
    [ -n "$(command -v qemu-system-x86_64)" ] && hyper+=("QEMU/KVM")
    [ -n "$(command -v vboxmanage)" ] && hyper+=("VirtualBox")
    if [ "${#hyper[@]}" -gt 0 ]; then
        echo "Hypervisors: ${BLUE}${hyper[*]}${NC}"
    else
        echo "Hypervisors: ${GREEN}None${NC}"
    fi
}

# Check for available software updates
check_updates() {
    local package_manager="None"
    local count=0
    if command -v apt >/dev/null; then
        package_manager="apt"
        count=$(apt-get --simulate --ignore-hold dist-upgrade | awk 'BEGIN { c=0 } /^Inst/ && $3 ~ /\[/ { c++ } END { print c }')
    elif command -v yum >/dev/null; then
        package_manager="yum"
        count=$({ yum check-update 2>/dev/null || :; } | awk 'BEGIN { c=0 } /^[a-zA-Z0-9]/ { c++ } END { print c }')
    elif command -v dnf >/dev/null; then
        package_manager="dnf"
        count=$(dnf repoquery --upgrades --qf '%{name}' 2>/dev/null | wc -l)
    fi
    if [ "$count" -gt 0 ]; then
        echo "Updates: ${YELLOW}$count packages available ($package_manager)${NC}"
    else
        echo "Updates: ${GREEN}None ($package_manager)${NC}"
    fi

    # Configured package repositories, read from the config files (no network access)
    [ "$DEBUG" = true ] || [ "$FULL" = true ] || return 0
    local -a repos=() words=() r_uris=() r_suites=()
    local n_repos=0 f line key val field i j

    if [ "$package_manager" = "apt" ]; then
        # One-line format: deb [options] uri suite components...
        local re_opts='^([[:space:]]*deb[[:space:]]+)\[[^]]*\](.*)$'
        for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.list; do
            [ -f "$f" ] || continue
            while IFS= read -r line || [ -n "$line" ]; do
                line=${line%%#*}
                [[ $line =~ $re_opts ]] && line="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"
                read -r -a words <<< "$line"
                [ "${#words[@]}" -ge 3 ] && [ "${words[0]}" = "deb" ] || continue
                repos[n_repos]="${words[*]:1}"; n_repos=$((n_repos + 1))
            done < "$f"
        done

        # deb822 format: one stanza per repository, fields may list several values
        local types uris suites comps enabled
        _up_stanza() {
            local state="" tail=""
            case " $types " in *" deb "*) ;; *) return 0 ;; esac
            read -r -a r_uris <<< "$uris"
            read -r -a r_suites <<< "$suites"
            read -r -a words <<< "$comps"
            for ((j = 0; j < ${#words[@]}; j++)); do tail+=" ${words[j]}"; done
            enabled=${enabled// /}
            case "${enabled,,}" in no|false|0) state=" (disabled)" ;; esac
            for ((i = 0; i < ${#r_uris[@]}; i++)); do
                for ((j = 0; j < ${#r_suites[@]}; j++)); do
                    repos[n_repos]="${r_uris[i]} ${r_suites[j]}${tail}${state}"
                    n_repos=$((n_repos + 1))
                done
            done
        }
        for f in /etc/apt/sources.list.d/*.sources; do
            [ -f "$f" ] || continue
            types=""; uris=""; suites=""; comps=""; enabled="yes"; field=""
            while IFS= read -r line || [ -n "$line" ]; do
                [[ $line == \#* ]] && continue
                if [[ $line =~ ^[[:space:]]*$ ]]; then
                    _up_stanza
                    types=""; uris=""; suites=""; comps=""; enabled="yes"; field=""
                    continue
                fi
                if [[ $line == [[:space:]]* ]]; then
                    val=" $line"        # continuation of the previous field
                else
                    key=${line%%:*}; val=${line#*:}; field=${key,,}
                    case "$field" in
                        types) types="" ;; uris) uris="" ;; suites) suites="" ;;
                        components) comps="" ;; enabled) enabled="" ;;
                    esac
                fi
                case "$field" in
                    types) types+=$val ;; uris) uris+=$val ;; suites) suites+=$val ;;
                    components) comps+=$val ;; enabled) enabled+=$val ;;
                esac
            done < "$f"
            _up_stanza
        done

    elif [ "$package_manager" = "yum" ] || [ "$package_manager" = "dnf" ]; then
        # [id] sections with name= and enabled=; disabled ones are only named
        local id name enabled disabled="" n_disabled=0
        _up_section() {
            [ -n "$id" ] || return 0
            case "${enabled,,}" in
                0|false|no)
                    disabled+="${disabled:+, }$id"; n_disabled=$((n_disabled + 1)) ;;
                *)
                    repos[n_repos]="$id${name:+ - $name}"; n_repos=$((n_repos + 1)) ;;
            esac
        }
        for f in /etc/yum.repos.d/*.repo; do
            [ -f "$f" ] || continue
            id=""; name=""; enabled="1"
            while read -r line || [ -n "$line" ]; do
                case "$line" in
                    "["*"]")
                        _up_section
                        id=${line#\[}; id=${id%\]}; name=""; enabled="1" ;;
                    name*=*|enabled*=*)
                        key=${line%%=*}; key=${key%"${key##*[! ]}"}
                        val=${line#*=}; val=${val#"${val%%[! ]*}"}
                        case "$key" in name) name=$val ;; enabled) enabled=$val ;; esac ;;
                esac
            done < "$f"
            _up_section
        done
        if [ "$n_disabled" -gt 15 ]; then
            repos[n_repos]="($n_disabled more repositories are configured but disabled)"; n_repos=$((n_repos + 1))
        elif [ "$n_disabled" -gt 0 ]; then
            repos[n_repos]="Disabled: $disabled"; n_repos=$((n_repos + 1))
        fi
    else
        return 0
    fi

    if [ "$n_repos" -eq 0 ]; then
        echo "Repositories: ${YELLOW}none configured${NC}"
    else
        echo "Repositories ($package_manager):"
        for ((i = 0; i < n_repos; i++)); do
            echo "  ${repos[i]}"
        done
    fi
    return 0
}

# Check for containers (Docker, Podman, or LXC), including stopped ones
check_containers() {
    local runtime=""
    local containers=""
    local version=""
    local active_count=0
    local inactive_count=0
    local error=""
    if command -v docker >/dev/null; then
        runtime="Docker"
        version=$(docker info --format '{{.ServerVersion}}' || echo "Unknown")
        containers=$(docker ps -a --format '{{.State}} {{.Names}}' 2>/tmp/docker_error || true)
        if [ -s /tmp/docker_error ]; then
            error=$(cat /tmp/docker_error)
            rm -f /tmp/docker_error
            echo "${RED}Containers: Error accessing runtime ($runtime)${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}Failed to access Docker: $error${NC}"
            fi
            return
        fi
        active_count=$(printf '%s' "$containers" | grep -c '^running ' || true)
        inactive_count=$(printf '%s' "$containers" | grep -cv '^running ' || true)
    elif command -v podman >/dev/null; then
        runtime="Podman"
        version=$(podman info --format '{{.Version.Version}}' || echo "Unknown")
        containers=$(podman ps -a --format '{{.State}} {{.Names}}' 2>/tmp/podman_error || true)
        if [ -s /tmp/podman_error ]; then
            error=$(cat /tmp/podman_error)
            rm -f /tmp/podman_error
            echo "Containers: ${RED}Error accessing runtime ($runtime)${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}Failed to access Podman: $error${NC}"
            fi
            return
        fi
        active_count=$(printf '%s' "$containers" | grep -c '^running ' || true)
        inactive_count=$(printf '%s' "$containers" | grep -cv '^running ' || true)
    elif command -v lxc-ls >/dev/null; then
        runtime="LXC"
        version=$(lxc-ls --version 2>/dev/null || echo "Unknown")
        containers=$(lxc-ls -1 2>/tmp/lxc_error | while read -r name; do
            state=$(lxc-info -n "$name" 2>/dev/null | grep 'State:' | awk '{print $2}' | tr '[:upper:]' '[:lower:]')
            echo "${state} ${name}"
        done | sort || echo "")
        if [ -s /tmp/lxc_error ]; then
            error=$(cat /tmp/lxc_error)
            rm -f /tmp/lxc_error
            echo "Containers: ${RED}Error accessing runtime ($runtime)${NC}"
            if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                echo "Details: ${RED}Failed to access LXC: $error${NC}"
            fi
            return
        fi
        active_count=$(printf '%s' "$containers" | grep -c '^running' || true)
        inactive_count=$(printf '%s' "$containers" | grep -cv '^running' || true)
    else
        runtime="None"
        version="N/A"
    fi
    if [ -n "$runtime" ] && [ $((active_count + inactive_count)) -gt 0 ]; then
        echo "Containers: ${YELLOW}$active_count active/$inactive_count inactive found ($runtime)${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details:"
            echo " Version: $version"
            printf '%s' "$containers" | while read -r status name; do
                if [ "$status" = "running" ]; then
                    echo " $name ${GREEN}$status${NC}"
                else
                    echo " $name ${RED}$status${NC}"
                fi
            done
        fi
    else
        echo "Containers: ${BLUE}None detected ($runtime)${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${BLUE}No containers found or container runtime not installed (Version: $version)${NC}"
        fi
    fi
}

# Check for NUT (Network UPS Tools) monitoring software
check_nut() {
    local nut_installed=false
    local nut_version=""
    local monitored_ups=()
    
    # Check if NUT is installed
    if command -v upsc >/dev/null 2>&1; then
        nut_installed=true
        nut_version=$(upsc -V 2>&1 | head -1 || echo "Unknown")
    fi
    
    if [ "$nut_installed" = false ]; then
        if [ "$DEBUG" = true ]; then
            echo "NUT: ${BLUE}Not detected${NC}"
        fi
        return
    fi
    
    # Get list of monitored UPS devices
    if command -v upsc >/dev/null 2>&1; then
        while IFS= read -r ups; do
            monitored_ups+=("$ups")
        done < <(upsc -l 2>/dev/null)
    fi
    
    # Output
    local ups_count=${#monitored_ups[@]}
    if [ "$ups_count" -eq 0 ]; then
        echo "NUT: ${YELLOW}Installed but no UPS monitored${NC} ($nut_version)"
    else
        echo "NUT: ${GREEN}Monitoring $ups_count UPS device(s)${NC} ($nut_version)"
    fi
    
    # Debug/Full mode details
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        if [ "$ups_count" -gt 0 ]; then
            echo "Monitored devices:"
            for ups in "${monitored_ups[@]}"; do
                echo "  - $ups"
                if [ "$FULL" = true ]; then
                    upsc "$ups" 2>/dev/null | sed 's/^/    /'
                fi
            done
        fi
        
        # Show NUT service status
        if systemctl is-active upsd >/dev/null 2>&1; then
            echo "Service: ${GREEN}upsd running${NC}"
        else
            echo "Service: ${RED}upsd not running${NC}"
        fi
    fi
}

# Check for CUPS (Common Unix Printing System)
check_cups() {
    local cups_installed=false
    local printer_count=0
    local printers=()
    
    # Check if CUPS is installed
    if command -v lpstat >/dev/null 2>&1; then
        cups_installed=true
    fi
    
    if [ "$cups_installed" = false ]; then
        if [ "$DEBUG" = true ]; then
            echo "CUPS: ${BLUE}Not detected${NC}"
        fi
        return
    fi
    
    # Get list of printers
    if command -v lpstat >/dev/null 2>&1; then
        while IFS= read -r printer; do
            printers+=("$printer")
            ((printer_count++))
        done < <(lpstat -p 2>/dev/null | awk '{print $2}')
    fi
    
    # Check if cupsd service is running
    local service_status=""
    if systemctl is-active cups >/dev/null 2>&1 || systemctl is-active cupsd >/dev/null 2>&1; then
        service_status="${GREEN}running${NC}"
    else
        service_status="${RED}not running${NC}"
    fi
    
    # Output
    if [ "$printer_count" -eq 0 ]; then
        echo "CUPS: ${YELLOW}Installed but no printers configured${NC} (service: $service_status)"
    else
        echo "CUPS: ${GREEN}$printer_count printer(s) configured${NC} (service: $service_status)"
    fi
    
    # Debug/Full mode details
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        if [ "$printer_count" -gt 0 ]; then
            echo "Configured printers:"
            for printer in "${printers[@]}"; do
                local status
                status=$(lpstat -p "$printer" 2>/dev/null | cut -d' ' -f4-)
                echo "  - $printer: $status"
                
                if [ "$FULL" = true ]; then
                    # Show printer details
                    lpstat -l -p "$printer" 2>/dev/null | sed 's/^/    /'
                fi
            done
        fi
        
        # Show default printer
        local default_printer
        default_printer=$(lpstat -d 2>/dev/null | awk '{print $NF}')
        if [ -n "$default_printer" ]; then
            echo "Default printer: $default_printer"
        fi
        
        # Show print queue
        if [ "$FULL" = true ]; then
            local queue
            queue=$(lpstat -o 2>/dev/null)
            if [ -n "$queue" ]; then
                echo "Print queue:"
                local queue_line
                while IFS= read -r queue_line; do
                    echo "  $queue_line"
                done <<< "$queue"
            else
                echo "Print queue: empty"
            fi
        fi
    fi
}

#──────────────────
# SECURITY CHECKS
#──────────────────

# Check firewall status (ufw or iptables)
check_firewall() {
    local details=()
    
    # Check FirewallD (RHEL, CentOS, Fedora, Rocky, Alma, SLES)
    if command -v firewall-cmd >/dev/null 2>&1; then
        local fw_state
        fw_state=$(firewall-cmd --state 2>/dev/null)
        if [ "$fw_state" = "running" ]; then
            echo "Firewall: ${GREEN}Active (firewalld)${NC}"
            
            # Get active zones
            local zones
            zones=$(firewall-cmd --get-active-zones 2>/dev/null)
            if [ -n "$zones" ]; then
                details+=("${YELLOW}Active zones:${NC}")
                while IFS= read -r line; do
                    details+=("  $line")
                done <<< "$zones"
            fi
            
            # Get default zone
            local default_zone
            default_zone=$(firewall-cmd --get-default-zone 2>/dev/null)
            if [ -n "$default_zone" ]; then
                details+=("${YELLOW}Default zone: $default_zone${NC}")
                
                # Show zone details in debug/full mode
                if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
                    local zone_info
                    zone_info=$(firewall-cmd --zone="$default_zone" --list-all 2>/dev/null)
                    if [ -n "$zone_info" ]; then
                        details+=("${YELLOW}Zone '$default_zone' configuration:${NC}")
                        while IFS= read -r line; do
                            details+=("  $line")
                        done <<< "$zone_info"
                    fi
                fi
            fi
        else
            echo "Firewall: ${BLUE}Inactive (firewalld installed but not running)${NC}"
            details+=("${RED}FirewallD is installed but not running${NC}")
        fi
    # Check UFW (Ubuntu, Debian)
    elif command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
        echo "Firewall: ${GREEN}Active (ufw)${NC}"
        details+=("${YELLOW}$(ufw status 2>/dev/null | grep -v 'Status:' || echo "No details available")${NC}")
    # Check iptables (fallback)
    elif command -v iptables >/dev/null && iptables -L -n -v 2>/dev/null | grep -q .; then
        echo "Firewall: ${GREEN}Active (iptables)${NC}"
        while read -r line; do
            [[ "$line" =~ ^[[:space:]]*[0-9] ]] && details+=("${YELLOW}$line${NC}")
        done < <(iptables -L -n -v 2>/dev/null | grep -v 'Chain' | grep -v 'target' | grep -v '^$' || echo "No details available")
    else
        echo "Firewall: ${BLUE}Inactive${NC}"
        details+=("${RED}No active firewall detected (firewalld, ufw, or iptables)${NC}")
    fi
    
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Details:"
        printf ' %s\n' "${details[@]}"
    fi
}

# Check if SSH root login is enabled
check_ssh_root() {
    if [ -f /etc/ssh/sshd_config ] && grep -q "^PermitRootLogin yes" /etc/ssh/sshd_config 2>/dev/null; then
        echo "SSH Root Login: ${RED}Enabled${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${RED}PermitRootLogin yes found in /etc/ssh/sshd_config${NC}"
        fi
    else
        echo "SSH Root Login: ${GREEN}Disabled${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${GREEN}No PermitRootLogin yes in /etc/ssh/sshd_config or file not found${NC}"
        fi
    fi
}

# Check for non-root users with sudo privileges (exclude root)
check_sudoers() {
    local file commands
    local details=()
    local users=""
    while read -r user; do
        # Skip root user
        if [ "$user" != "root" ]; then
            file=$(grep -lE "^${user}.*ALL" /etc/sudoers /etc/sudoers.d/* 2>/dev/null)
            if [ -n "$file" ]; then
                users+="$user "
                # Check if user has full access or specific commands
                local access="Full access"
                commands=$(grep -hE "^${user}" "$file" 2>/dev/null | grep -v "ALL=(ALL:ALL) ALL" | awk '{$1=""; print $0}' | sed 's/^[ \t]*//' | tr -d '\n' || echo "")
                if [ -n "$commands" ]; then
                    access="Commands: $commands"
                fi
                details+=("User: $user")
                details+=("  Access: $access")
                details+=("  Defined in: $file")
            fi
        fi
    done < <(grep -hE '^[[:alnum:]]+.*ALL' /etc/sudoers /etc/sudoers.d/* 2>/dev/null | awk '{print $1}' | sort -u || echo "")
    if [ -n "$users" ]; then
        echo "Sudoers: ${YELLOW}Users detected${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details:"
            printf " %s\n" "${details[@]}"
        fi
    else
        echo "Sudoers: ${GREEN}No foreign sudoers found${NC}"
    fi
}

# Check members of the sudo or wheel group
check_sudo_users() {
    local label members
    if getent group sudo >/dev/null 2>&1; then
        label="Sudo Users"
        members=$(getent group sudo | cut -d: -f4 | tr ',' '\n' | grep -v '^$' | sort)
    elif getent group wheel >/dev/null 2>&1; then
        label="Wheel Users"
        members=$(getent group wheel | cut -d: -f4 | tr ',' '\n' | grep -v '^$' | sort)
    else
        echo "Sudo/Wheel Users: ${BLUE}No sudo or wheel group found${NC}"
        return
    fi
    if [ -n "$members" ]; then
        local user_list
        user_list=$(echo "$members" | tr '\n' ' ' | sed 's/ $//')
        echo "${label}: ${YELLOW}${user_list}${NC}"
    else
        echo "${label}: ${GREEN}No members${NC}"
    fi
}

#───────────────
# SANITY CHECKS
#───────────────

# Check for open network ports
check_open_ports() {
    local detail=false
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then detail=true; fi

    # _op_fullname <name> <pid>: ss cuts process names at 15 characters; the full name
    # is taken from /proc when it continues the cut one. Result in OP_NAME.
    _op_fullname() {
        OP_NAME=$1
        [ "${#1}" -eq 15 ] || return 0
        local full
        full=$(readlink "/proc/$2/exe" 2>/dev/null)
        full=${full% (deleted)}; full=${full##*/}
        if [[ $full != "$1"* ]]; then
            full=""
            { IFS= read -r -d '' full < "/proc/$2/cmdline"; } 2>/dev/null
            full=${full%% *}; full=${full##*/}
        fi
        if [[ $full == "$1"* ]]; then OP_NAME=$full; fi
        return 0
    }

    # _op_listeners <-4|-6>: listeners as "proto address:port [process]", sorted by port.
    # The address family is asked of ss rather than guessed from the address, whose
    # format differs between ss versions ("*:22" is IPv4 in old releases). The owning
    # process is only looked up for the detailed listing; sockets held by the kernel
    # (VXLAN, NFS, WireGuard) have none.
    _op_listeners() {
        local opts=-tuln proto addr pid name key prev="" names="" by_systemd=false
        [ "$detail" = true ] && opts=-tulnp
        # awk prints "port proto address pid name" for every process holding a listener;
        # the process part is users:(("name",pid=N,fd=N),...) or, in old ss, ("name",N,N)
        while read -r _ proto addr pid name; do
            key="$proto $addr"
            if [ "$key" != "$prev" ]; then
                if [ -n "$prev" ]; then
                    [ -z "$names" ] && [ "$by_systemd" = true ] && names="systemd"
                    echo "$prev $names"
                fi
                prev=$key; names=""; by_systemd=false
            fi
            [ -n "$name" ] || continue
            # systemd keeps a copy of every socket it activates a service on
            if [ "$name" = "systemd" ]; then by_systemd=true; continue; fi
            _op_fullname "$name" "$pid"
            case "/$names/" in
                *"/$OP_NAME/"*) ;;
                *) names+="${names:+/}$OP_NAME" ;;
            esac
        done < <(ss "$1" "$opts" 2>/dev/null | awk '
            $1 != "Netid" && $5 ~ /:[0-9]+$/ {
                n = split($5, a, ":")
                head = a[n] " " $1 " " $5
                rest = $0
                found = 0
                while (match(rest, /\("[^"]*",(pid=)?[0-9]+/)) {
                    ent = substr(rest, RSTART + 2, RLENGTH - 2)
                    rest = substr(rest, RSTART + RLENGTH)
                    q = index(ent, "\"")
                    pid = substr(ent, q + 2)
                    sub(/^pid=/, "", pid)
                    out = head " " pid " " substr(ent, 1, q - 1)
                    if (!(out in seen)) { seen[out] = 1; print out }
                    found = 1
                }
                if (!found && !(head in seen)) { seen[head] = 1; print head " -" }
            }' | sort -k1,1n -k2,2 -k3,3)
        if [ -n "$prev" ]; then
            [ -z "$names" ] && [ "$by_systemd" = true ] && names="systemd"
            echo "$prev $names"
        fi
    }
    # _op_numbers <listeners>: the port numbers as "22, 80, 443"
    _op_numbers() {
        local out="" last="" port
        while read -r _ port _; do
            port=${port##*:}
            if [ -z "$port" ] || [ "$port" = "$last" ]; then continue; fi
            out+="${out:+, }$port"; last=$port
        done <<< "$1"
        echo "$out"
    }

    local v4_ports v6_ports dual
    v4_ports=$(_op_listeners -4)
    v6_ports=$(_op_listeners -6)
    # An IPv6 socket shown as "*:port" accepts IPv4 connections as well (dual-stack)
    dual=$(grep -E '^[a-z]+ \*' <<< "$v6_ports")
    if [ -n "$dual" ]; then
        v4_ports=$(printf '%s\n' "$v4_ports" "$dual" \
            | awk 'NF { n = split($2, a, ":"); print a[n], $0 }' | sort -k1,1n -k2,2 -k3,3 -u | cut -d' ' -f2-)
    fi

    if [ -n "$v4_ports$v6_ports" ]; then
        # Services usually found on a port: a best guess, shown next to the process that
        # really holds the port, or on its own when the socket has no process
        declare -A port_services
        port_services["tcp/20"]="ftp-data"
        port_services["tcp/21"]="ftp"
        port_services["tcp/22"]="ssh"
        port_services["tcp/23"]="telnet"
        port_services["tcp/25"]="smtp"
        port_services["tcp/53"]="dns"
        port_services["udp/53"]="dns"
        port_services["udp/67"]="dhcp-server"
        port_services["udp/68"]="dhcp-client"
        port_services["tcp/80"]="http"
        port_services["tcp/81"]="http-alt"
        port_services["tcp/85"]="local-service"
        port_services["tcp/88"]="kerberos"
        port_services["tcp/110"]="pop3"
        port_services["tcp/111"]="rpcbind"
        port_services["udp/111"]="rpcbind"
        port_services["tcp/137"]="netbios-ns"
        port_services["tcp/138"]="netbios-dgm"
        port_services["tcp/139"]="netbios-smb"
        port_services["tcp/143"]="imap"
        port_services["tcp/161"]="snmp"
        port_services["udp/161"]="snmp"
        port_services["tcp/162"]="snmp-trap"
        port_services["tcp/179"]="bgp"
        port_services["udp/323"]="chronyd"
        port_services["tcp/389"]="ldap"
        port_services["tcp/443"]="https"
        port_services["tcp/445"]="smb"
        port_services["tcp/464"]="kerberos-passwd"
        port_services["tcp/465"]="smtps"
        port_services["udp/500"]="ipsec-ike"
        port_services["tcp/514"]="syslog"
        port_services["udp/514"]="syslog"
        port_services["tcp/587"]="smtp-submission"
        port_services["tcp/636"]="ldaps"
        port_services["tcp/873"]="rsync"
        port_services["tcp/993"]="imaps"
        port_services["tcp/995"]="pop3s"
        port_services["tcp/1080"]="socks-proxy"
        port_services["tcp/1194"]="openvpn"
        port_services["udp/1194"]="openvpn"
        port_services["tcp/1433"]="mssql"
        port_services["tcp/1521"]="oracle"
        port_services["tcp/1723"]="pptp"
        port_services["tcp/2003"]="graphite"
        port_services["tcp/2049"]="nfs"
        port_services["tcp/2083"]="cpanel"
        port_services["tcp/2087"]="whm"
        port_services["tcp/2112"]="kube-vip-metrics"
        port_services["tcp/2181"]="zookeeper"
        port_services["tcp/2222"]="ssh-alt"
        port_services["tcp/2375"]="docker"
        port_services["tcp/2376"]="docker-tls"
        port_services["tcp/2379"]="etcd-client"
        port_services["tcp/2380"]="etcd-peer"
        port_services["tcp/2381"]="etcd-metrics"
        port_services["tcp/2382"]="etcd-client-http"
        port_services["tcp/3000"]="grafana"
        port_services["tcp/3001"]="redis-alt"
        port_services["tcp/3128"]="squid-proxy"
        port_services["tcp/3260"]="iscsi"
        port_services["tcp/3300"]="ceph-mon-msgr2"
        port_services["tcp/3306"]="mysql"
        port_services["tcp/3389"]="rdp"
        port_services["tcp/4200"]="angular-dev"
        port_services["tcp/4222"]="nats"
        port_services["tcp/4240"]="cilium-health"
        port_services["tcp/4244"]="hubble-server"
        port_services["tcp/4245"]="hubble-relay"
        port_services["tcp/4317"]="opentelemetry"
        port_services["udp/4500"]="ipsec-nat"
        port_services["udp/4789"]="vxlan"
        port_services["tcp/5000"]="flask/docker-registry"
        port_services["tcp/5100"]="socklist"
        port_services["udp/5405"]="corosync"
        port_services["udp/5406"]="corosync"
        port_services["tcp/5432"]="postgresql"
        port_services["tcp/5601"]="kibana"
        port_services["tcp/5672"]="rabbitmq"
        port_services["tcp/5900"]="vnc"
        port_services["tcp/5901"]="vnc-1"
        port_services["tcp/5984"]="couchdb"
        port_services["udp/6081"]="geneve"
        port_services["tcp/6379"]="redis"
        port_services["tcp/6443"]="kubernetes-api"
        port_services["tcp/6789"]="ceph-mon"
        port_services["tcp/6875"]="unknown"
        port_services["tcp/8000"]="http-dev"
        port_services["tcp/8001"]="kubernetes-proxy"
        port_services["tcp/8080"]="http-proxy"
        port_services["tcp/8086"]="influxdb"
        port_services["tcp/8330"]="unknown"
        port_services["tcp/8443"]="https-alt"
        port_services["udp/8472"]="vxlan-overlay"
        port_services["tcp/8585"]="unknown"
        port_services["tcp/9000"]="portainer"
        port_services["tcp/9080"]="haproxy-stats"
        port_services["tcp/9090"]="prometheus"
        port_services["tcp/9091"]="bacula"
        port_services["tcp/9092"]="kafka"
        port_services["tcp/9093"]="alertmanager"
        port_services["tcp/9200"]="elasticsearch"
        port_services["tcp/9300"]="elasticsearch-cluster"
        port_services["tcp/9345"]="rke2-supervisor"
        port_services["tcp/9600"]="logstash"
        port_services["tcp/9879"]="cilium-agent-health"
        port_services["tcp/9890"]="cilium-agent-gops"
        port_services["tcp/9962"]="cilium-agent-metrics"
        port_services["tcp/9963"]="cilium-operator-metrics"
        port_services["tcp/9964"]="cilium-envoy-metrics"
        port_services["tcp/9965"]="hubble-metrics"
        port_services["udp/9987"]="teamspeak-voice"
        port_services["tcp/10000"]="webmin"
        port_services["tcp/10010"]="containerd-cri-stream"
        port_services["tcp/10011"]="teamspeak-query"
        port_services["tcp/10248"]="kubelet-healthz"
        port_services["tcp/10249"]="kube-proxy-metrics"
        port_services["tcp/10250"]="kubelet"
        port_services["tcp/10255"]="kubelet-readonly"
        port_services["tcp/10256"]="kube-proxy-healthz"
        port_services["tcp/10257"]="kube-controller-manager"
        port_services["tcp/10258"]="cloud-controller-manager"
        port_services["tcp/10259"]="kube-scheduler"
        port_services["tcp/11211"]="memcached"
        port_services["tcp/15672"]="rabbitmq-mgmt"
        port_services["tcp/25565"]="minecraft"
        port_services["udp/27015"]="source-game"
        port_services["tcp/27017"]="mongodb"
        port_services["tcp/30033"]="teamspeak-filetransfer"
        port_services["udp/51820"]="wireguard"
        # _op_list <listeners>: one line per listener, as "(process, usual service)"
        _op_list() {
            local proto addr_port proc port service desc lp ls
            if [ -z "$1" ]; then
                echo "  None"
                return 0
            fi
            while read -r proto addr_port proc; do
                port=${addr_port##*:}
                service=${port_services["$proto/$port"]:-}
                [ "$service" = "unknown" ] && service=""
                # Check if port is in Ceph OSD/mgr/mds range (6800-7568); the range is wide,
                # so it is only a guess for sockets whose process is not known
                if [ -z "$service" ] && [ -z "$proc" ] && [ "$port" -ge 6800 ] && [ "$port" -le 7568 ]; then
                    service="ceph-osd/mgr/mds"
                fi
                desc=$service
                if [ -n "$proc" ]; then
                    desc=$proc
                    # The usual service is added when it says more than the process name:
                    # "etcd, etcd-metrics" and "nginx, http", but not "sshd, ssh"
                    lp=${proc,,}; ls=${service,,}
                    if [ -n "$service" ]; then
                        if [[ $ls == "$lp"-* ]] || { [[ $lp != *"$ls"* ]] && [[ $ls != "$lp"* ]]; }; then
                            desc="$proc, $service"
                        fi
                    fi
                fi
                echo "  $proto $addr_port (${desc:-unknown})"
            done <<< "$1"
        }

        local ipv4_ports ipv6_ports
        ipv4_ports=$(_op_numbers "$v4_ports")
        ipv6_ports=$(_op_numbers "$v6_ports")
        if [ "$detail" = true ]; then
            echo "Open Ports: Detected"
            echo "Details:"
            echo "IPv4 Ports:"
            _op_list "$v4_ports"
            echo
            echo "IPv6 Ports:"
            _op_list "$v6_ports"
        else
            echo "Open Ports:"
            echo " IPv4: ${YELLOW}$ipv4_ports${NC}"
            if [ -n "$ipv6_ports" ]; then echo " IPv6: ${YELLOW}$ipv6_ports${NC}"; fi
        fi
    else
        echo "${GREEN}Open Ports: None detected${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${GREEN}No open ports found or ss command failed${NC}"
        fi
    fi
}

# Check for root mail alias configuration
check_root_mail() {
    local alias=""
    local source=""
    if [ -f /etc/aliases ] && grep -q "^root:" /etc/aliases 2>/dev/null; then
        alias=$(grep "^root:" /etc/aliases 2>/dev/null | awk '{print $2}' || echo "Unknown")
        source="/etc/aliases"
    elif [ -f /etc/postfix/aliases ] && grep -q "^root:" /etc/postfix/aliases 2>/dev/null; then
        alias=$(grep "^root:" /etc/postfix/aliases 2>/dev/null | awk '{print $2}' || echo "Unknown")
        source="/etc/postfix/aliases"
    fi
    if [ -n "$alias" ] && [ "$alias" != "Unknown" ]; then
        echo "Root Mail: ${BLUE}Configured${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${BLUE}Forwarded to $alias (Source: $source)${NC}"
        fi
    else
        echo "Root Mail: ${YELLOW}Not configured${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            echo "Details: ${YELLOW}No root mail alias found in /etc/aliases or /etc/postfix/aliases${NC}"
        fi
    fi
}

# Check for running services
check_services() {
    local details=()
    local running_count=0
    local failed_count=0
    local init_system=""
    local timer_details=()
    local timer_count
    # Check if systemd is present (see https://www.freedesktop.org/software/systemd/man/latest/sd_booted.html)
    if [ -d /run/systemd/system ]; then
        init_system="systemd"
        running_count=$(systemctl list-units --type=service --state=running --no-legend --no-pager 2>/dev/null | wc -l)
        failed_count=$(systemctl list-units --type=service --state=failed --no-legend --no-pager 2>/dev/null | wc -l)

        # Check timers - count all timers (excluding header and footer)
        timer_count=$(systemctl list-units --type=timer --no-legend --no-pager 2>/dev/null | wc -l)

        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            while read -r service _ _ status _; do
                if [ "$status" = "failed" ]; then
                    details+=("$service ${RED}$status${NC}")
                else
                    details+=("$service ${GREEN}$status${NC}")
                fi
            done < <(systemctl list-units --type=service --state=running,failed --no-legend --no-pager 2>/dev/null || true)
            if [ "${#details[@]}" -eq 0 ]; then
                details+=("${RED}No services found or systemctl command failed${NC}")
            fi

            # Get timer details - extract timer names and next run time
            if [ "$timer_count" -gt 0 ]; then
                while read -r timer _ _ status; do
                    read -r dow date time _ < <(systemctl list-timers --no-legend --no-pager "$timer" )
                    case $dow in
                        '-'|'n/a')
                            timer_details+=("  $timer ${YELLOW}(inactive)${NC}") ;;
                        *)
                            timer_details+=("  $timer ${GREEN}(next: ${date} ${time})${NC}") ;;
                    esac
                done < <(systemctl list-units --type=timer --no-legend --no-pager 2>/dev/null)
            fi
        fi
    else
        init_system="unknown"
        echo "${RED}Services: No init system detected${NC}"
        details=("${RED}No init system detected${NC}")
    fi
    # Standard mode output
    if [ $((running_count + failed_count)) -gt 0 ]; then
        echo "Services: ${BLUE}$running_count running ($init_system)${NC}"
        [ "$failed_count" -gt 0 ] && echo "Failed Services: ${RED}$failed_count ($init_system)${NC}"
    else
        echo "Services: ${RED}None detected${NC}"
    fi
    if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
        echo "Details:"
        printf '  %s\n' "${details[@]}"
    fi
    # Add timer info if systemd
    if [ "$init_system" = "systemd" ] && [ "$timer_count" -gt 0 ]; then
        echo "Systemd Timers: ${BLUE}$timer_count timers${NC}"
        if [ "$DEBUG" = true ] || [ "$FULL" = true ]; then
            if [ "${#timer_details[@]}" ]; then
                echo "${NC}Timer List:"
                printf '%s\n' "${timer_details[@]}"
            fi
        fi
    fi
}

# Check for processes and flag D state processes
check_processes() {
    local total_processes running_processes sleeping_processes dstate_processes zombie_processes
    total_processes=$(ps aux --no-headers 2>/dev/null | wc -l || echo 0)
    running_processes=$(ps aux --no-headers 2>/dev/null | awk '$8 == "R" || $8 ~ /^R/ {print}' | wc -l || echo 0)
    sleeping_processes=$(ps aux --no-headers 2>/dev/null | awk '$8 == "S" || $8 ~ /^S/ {print}' | wc -l || echo 0)
    dstate_processes=$(ps aux --no-headers 2>/dev/null | awk '$8 == "D" || $8 ~ /^D/ {print}' | wc -l || echo 0)
    zombie_processes=$(ps aux --no-headers 2>/dev/null | awk '$8 == "Z" || $8 ~ /^Z/ {print}' | wc -l || echo 0)

    # Standard mode output
    if [ "$DEBUG" = false ] && [ "$FULL" = false ]; then
        echo -n "Processes: ${BLUE}$total_processes total${NC}"
        if [ "$dstate_processes" -gt 0 ]; then
            echo -n ", ${RED}$dstate_processes in D state${NC}"
        fi
        if [ "$zombie_processes" -gt 0 ]; then
            echo -n ", ${YELLOW}$zombie_processes zombies${NC}"
        fi
        echo

        # Show D state processes even in normal mode
        if [ "$dstate_processes" -gt 0 ]; then
            ps aux --no-headers 2>/dev/null | awk '$8 == "D" || $8 ~ /^D/' | while read -r line; do
                pid=$(echo "$line" | awk '{print $2}')
                user=$(echo "$line" | awk '{print $1}')
                cmd=$(echo "$line" | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}' | cut -c1-60)
                echo "  ${RED}D state PID $pid ($user): $cmd${NC}"
            done
        fi

        # Show zombie processes even in normal mode
        if [ "$zombie_processes" -gt 0 ]; then
            ps aux --no-headers 2>/dev/null | awk '$8 == "Z" || $8 ~ /^Z/' | while read -r line; do
                pid=$(echo "$line" | awk '{print $2}')
                user=$(echo "$line" | awk '{print $1}')
                ppid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
                cmd=$(echo "$line" | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}' | cut -c1-60)
                echo "  ${YELLOW}Zombie PID $pid ($user, PPID: $ppid): $cmd${NC}"
            done
        fi
    else
        # Debug/Full mode output
        echo -n "${NC}Processes: ${BLUE}$total_processes total${NC}"
        echo -n " (${GREEN}$running_processes running${NC}, ${BLUE}$sleeping_processes sleeping${NC}"
        if [ "$dstate_processes" -gt 0 ]; then
            echo -n ", ${RED}$dstate_processes D state${NC}"
        fi
        if [ "$zombie_processes" -gt 0 ]; then
            echo -n ", ${YELLOW}$zombie_processes zombies${NC}"
        fi
        echo ")"

        # Show D state processes with full details
        if [ "$dstate_processes" -gt 0 ]; then
            echo "${RED}D State Processes (stuck in uninterruptible sleep):${NC}"
            ps aux --no-headers 2>/dev/null | awk '$8 == "D" || $8 ~ /^D/' | while read -r line; do
                pid=$(echo "$line" | awk '{print $2}')
                user=$(echo "$line" | awk '{print $1}')
                cpu=$(echo "$line" | awk '{print $3}')
                mem=$(echo "$line" | awk '{print $4}')
                cmd=$(echo "$line" | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}')
                echo "  ${RED}PID $pid - User: $user, CPU: $cpu%, MEM: $mem% - $cmd${NC}"
            done
        fi

        # Show zombie processes with full details
        if [ "$zombie_processes" -gt 0 ]; then
            echo "${YELLOW}Zombie Processes:${NC}"
            ps aux --no-headers 2>/dev/null | awk '$8 == "Z" || $8 ~ /^Z/' | while read -r line; do
                pid=$(echo "$line" | awk '{print $2}')
                user=$(echo "$line" | awk '{print $1}')
                ppid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
                cmd=$(echo "$line" | awk '{for(i=11;i<=NF;i++) printf $i" "; print ""}')
                echo "  ${YELLOW}PID $pid - User: $user, PPID: $ppid - $cmd${NC}"
            done
        fi
    fi
}

#────────────────
# MAIN EXECUTION 
#────────────────

# List of system info checks
SYSTEM_CHECKS=(
    "Hostname:check_hostname"
    "Distribution:check_distro"
    "Kernel:check_kernel"
    "Subscription:check_sub"
    "Cluster/HA:check_cluster"
    "System Type:check_systype"
    "BIOS:check_bios"
    "CPU:check_cpu"
    "Memory:check_memory"
    "Memory Modules:check_dimms"
    "GPU:check_gpu"
    "Sensors:check_sensors"
    "Time:check_time"
    "Uptime:check_uptime"
    "Load:check_load"
    "Disks:check_disks"
    "UPS:check_ups"
)

# List of networking checks
NETWORKING_CHECKS=(
    "Network Interfaces:check_network"
    "Routing:check_route"
    "DNS:check_dns"
    "Ping Test:check_ping"
    "Hosts Configuration:check_hosts"
)

# List of software checks
SOFTWARE_CHECKS=(
    "Hosting Panels:check_panels"
    "Hypervisors:check_hypervisors"
    "Updates:check_updates"
    "Containers:check_containers"
    "NUT:check_nut"
    "CUPS:check_cups"
)

# List of security checks
SECURITY_CHECKS=(
    "Firewall:check_firewall"
    "SSH Root:check_ssh_root"
    "Sudoers:check_sudoers"
    "Sudo/Wheel Users:check_sudo_users"
)

# List of sanity checks
SANITY_CHECKS=(
    "Open Ports:check_open_ports"
    "Root Mail:check_root_mail"
    "Processes:check_processes"
    "Services:check_services"
)

# Execute checks with spinners
echo "${BLUE}System Info${NC}"
echo "${BLUE}────────────${NC}"
for check in "${SYSTEM_CHECKS[@]}"; do
    description=$(echo "$check" | cut -d':' -f1)
    func=$(echo "$check" | cut -d':' -f2)
    run_check "$description" "$func"
done
echo

echo "${BLUE}Networking${NC}"
echo "${BLUE}──────────${NC}"
for check in "${NETWORKING_CHECKS[@]}"; do
    description=$(echo "$check" | cut -d':' -f1)
    func=$(echo "$check" | cut -d':' -f2)
    run_check "$description" "$func"
done
echo

echo "${BLUE}Software${NC}"
echo "${BLUE}────────${NC}"
for check in "${SOFTWARE_CHECKS[@]}"; do
    description=$(echo "$check" | cut -d':' -f1)
    func=$(echo "$check" | cut -d':' -f2)
    run_check "$description" "$func"
done
echo

echo "${BLUE}Security${NC}"
echo "${BLUE}────────${NC}"
for check in "${SECURITY_CHECKS[@]}"; do
    description=$(echo "$check" | cut -d':' -f1)
    func=$(echo "$check" | cut -d':' -f2)
    run_check "$description" "$func"
done
echo

echo "${BLUE}Sanity${NC}"
echo "${BLUE}──────${NC}"
for check in "${SANITY_CHECKS[@]}"; do
    description=$(echo "$check" | cut -d':' -f1)
    func=$(echo "$check" | cut -d':' -f2)
    run_check "$description" "$func"
done
echo
if [ $CHECK_ERRORS -eq 0 ] && [ $CHECK_WARNINGS -eq 0 ]; then
    echo "${GREEN} ✓ System profiling complete!${NC}"
elif [ $CHECK_ERRORS -gt 0 ]; then
    echo "${RED} ⚠ System profiling completed with $CHECK_ERRORS error(s) and $CHECK_WARNINGS warning(s)${NC}"
else
    echo "${YELLOW} ✓ System profiling completed with $CHECK_WARNINGS warning(s)${NC}"
fi

# Display error/warning summary if any issues found
if [ $CHECK_ERRORS -gt 0 ] || [ $CHECK_WARNINGS -gt 0 ]; then
    echo
    echo "${BLUE}════════════════════════════════════════════${NC}"
    echo "${YELLOW} Issue Summary${NC}"
    echo "${BLUE}════════════════════════════════════════════${NC}"
    
    if [ $CHECK_ERRORS -gt 0 ]; then
        echo
        echo "${RED}Errors:${NC}"
        for msg in "${ERROR_MESSAGES[@]}"; do
            echo "  ${RED}✗${NC} $msg"
        done
    fi
    
    if [ $CHECK_WARNINGS -gt 0 ]; then
        echo
        echo "${YELLOW}Warnings:${NC}"
        for msg in "${WARNING_MESSAGES[@]}"; do
            echo "  ${YELLOW}⚠${NC} $msg"
        done
    fi
    echo
    echo "${BLUE}════════════════════════════════════════════${NC}"
fi
echo

# vim: ai ts=4 sw=4 et sts=4 ft=sh
