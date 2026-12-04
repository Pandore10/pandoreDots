#!/bin/sh

# 1. Temperatura da CPU (prioriza hwmon de CPU, depois thermal_zone, depois fallback genérico)
cpu_t=""
for h in /sys/class/hwmon/hwmon*; do
    [ -r "$h/name" ] || continue
    hname=$(cat "$h/name" 2>/dev/null)
    case "$hname" in
        k10temp|coretemp|zenpower|*cpu*)
            for inp in "$h"/temp*_input; do
                [ -r "$inp" ] || continue
                val=$(cat "$inp" 2>/dev/null)
                if [ -n "$val" ] && [ "$val" -gt 0 ]; then
                    cpu_t=$((val / 1000))
                    break 2
                fi
            done
            ;;
    esac
done

if [ -z "$cpu_t" ]; then
    for z in /sys/class/thermal/thermal_zone*; do
        [ -r "$z/type" ] && [ -r "$z/temp" ] || continue
        tname=$(cat "$z/type" 2>/dev/null)
        case "$tname" in
            *x86_pkg_temp*|*k10temp*|*coretemp*|*cpu*|*acpitz*|*soc*)
                val=$(cat "$z/temp" 2>/dev/null)
                if [ -n "$val" ] && [ "$val" -gt 0 ]; then
                    cpu_t=$((val / 1000))
                    break
                fi
                ;;
        esac
    done
fi

if [ -z "$cpu_t" ]; then
    for inp in /sys/class/hwmon/hwmon*/temp1_input /sys/class/thermal/thermal_zone*/temp; do
        [ -r "$inp" ] || continue
        val=$(cat "$inp" 2>/dev/null)
        if [ -n "$val" ] && [ "$val" -gt 0 ]; then
            cpu_t=$((val / 1000))
            break
        fi
    done
fi

# 2. Uso de CPU via /proc/stat comparado à leitura anterior
stat_line=$(awk '/^cpu / {print $2, $3, $4, $5, $6, $7, $8}' /proc/stat)
set -- $stat_line
idle_now=$(( ${4:-0} + ${5:-0} ))
total_now=$(( ${1:-0} + ${2:-0} + ${3:-0} + ${4:-0} + ${5:-0} + ${6:-0} + ${7:-0} ))

state_file="/tmp/qs_cpu_stat_${UID:-$(id -u)}"
cpu_u="--"
if [ -r "$state_file" ]; then
    read prev_total prev_idle < "$state_file"
    dt=$((total_now - prev_total))
    di=$((idle_now - prev_idle))
    if [ "$dt" -gt 0 ]; then
        cpu_u=$(( (100 * (dt - di)) / dt ))
    fi
fi
printf "%s %s\n" "$total_now" "$idle_now" > "$state_file"

# 3. Uso de memória via /proc/meminfo
mem_u=$(awk '
    /MemTotal:/ { total = $2 }
    /MemAvailable:/ { avail = $2 }
    END {
        if (total > 0 && avail >= 0) {
            used = total - avail
            printf "%d", (used * 100) / total
        } else {
            print "--"
        }
    }
' /proc/meminfo)

# 4. GPU (nvidia-smi primeiro, depois hwmon de AMD/Nouveau/Xe)
gpu_u="--"
gpu_t="--"
if command -v nvidia-smi >/dev/null 2>&1; then
    nv=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)
    if [ -n "$nv" ]; then
        gpu_u=$(printf "%s" "$nv" | cut -d',' -f1 | tr -d ' ')
        gpu_t=$(printf "%s" "$nv" | cut -d',' -f2 | tr -d ' ')
    fi
fi

if [ "$gpu_t" = "--" ] || [ "$gpu_u" = "--" ]; then
    for h in /sys/class/hwmon/hwmon*; do
        [ -r "$h/name" ] || continue
        hname=$(cat "$h/name" 2>/dev/null)
        case "$hname" in
            *amdgpu*|*nouveau*|*xe*)
                if [ "$gpu_t" = "--" ] && [ -r "$h/temp1_input" ]; then
                    tval=$(cat "$h/temp1_input" 2>/dev/null)
                    [ -n "$tval" ] && [ "$tval" -gt 0 ] && gpu_t=$((tval / 1000))
                fi
                if [ "$gpu_u" = "--" ] && [ -r "$h/device/gpu_busy_percent" ]; then
                    uval=$(cat "$h/device/gpu_busy_percent" 2>/dev/null)
                    [ -n "$uval" ] && gpu_u="$uval"
                fi
                ;;
        esac
    done
fi

printf "%s|%s|%s|%s|%s\n" "${cpu_t:-"--"}" "${cpu_u}" "${gpu_u}" "${gpu_t}" "${mem_u}"