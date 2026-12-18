#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/common.sh"
source "$ROOT/guard/check.sh"
source "$ROOT/collector/rules.sh"
PROC=${PROC:-/proc}
SYS=${SYS:-/sys}
mkdir -p "$C"
history="$C/history.csv"
if [[ ! -s $history ]]; then
  echo 'time,cpu,ram,disk_free,net_kib,load1,cores,temp_c,tasks,mood,rx_kib,tx_kib,idle_s,guard' > "$history"
fi
touch "$C/alerts.log"
cores=$(awk '/^cpu[0-9]+ /{n++} END{print n?n:1}' "$PROC/stat")
identity="${PET_USER:-$(id -un)}@${PET_HOST:-$(uname -n)}"
printf '%s,%s,%s\n' "${identity//[^a-zA-Z0-9_.@-]/_}" "$INTERVAL" "${PET_SCOPE:-local}" > "$C/source.csv"

counters() {
  read -r total idle < <(awk '/^cpu /{for(i=2;i<=9;i++) s+=$i; printf "%.0f %.0f\n",s,$5+$6;exit}' "$PROC/stat")
  read -r rx tx < <(awk 'NR>2 && $1!="lo:" {r+=$2;t+=$10} END{printf "%.0f %.0f\n",r,t}' "$PROC/net/dev")
  read -r uptime _ < "$PROC/uptime"
}
temperature() {
  local f type value
  for f in "$SYS"/class/thermal/thermal_zone*/temp "$SYS"/class/hwmon/hwmon*/temp*_input; do
    [[ -r $f ]] || continue
    if [[ -r ${f%/*}/type ]]; then read -r type < "${f%/*}/type" || continue
    elif [[ -r ${f%/*}/name ]]; then read -r type < "${f%/*}/name" || continue
    else continue
    fi
    case "${type,,}" in
      *cpu*|*x86_pkg*|coretemp|k10temp|zenpower)
        read -r value < "$f" || continue
        [[ $value =~ ^[0-9]+$ ]] && ((value>0 && value<150000)) || continue
        awk -v t="$value" 'BEGIN{printf "%.1f",t/1000}'
        return ;;
    esac
  done
  echo NA
}
measure() {
  local last_total=$total last_idle=$idle last_rx=$rx last_tx=$tx last_time=$uptime threads
  counters
  read -r cpu net rxrate txrate < <(awk -v dt="$((total-last_total))" -v di="$((idle-last_idle))" \
    -v dr="$((rx-last_rx))" -v dw="$((tx-last_tx))" -v u="$uptime" -v p="$last_time" 'BEGIN{
    s=u-p; if(s<=0)s=1
    r=dr>0?dr/1024/s:0; w=dw>0?dw/1024/s:0
    c=dt>0?100*(dt-di)/dt:0
    printf "%.2f %.2f %.2f %.2f\n",c<0?0:(c>100?100:c),r+w,r,w
  }')
  ram=$(awk '/^MemTotal:/{m=$2} /^MemAvailable:/{a=$2} END{printf "%.2f",100*(m-a)/m}' "$PROC/meminfo")
  disk=$(df -Pk "$C" | awk 'NR==2 {printf "%.3f",100*$4/$2}')
  read -r load _ _ threads _ < "$PROC/loadavg"
  tasks=${threads#*/}
  temp=$(temperature)
}

declare -A active=() previous=()
idle_start=0
guard_until=0
counters
sleep 1
while :; do
  measure
  now=$(date +%s)
  check_guard
  active=()
  while read -r flag; do active[$flag]=1; done < <(conditions)
  if [[ ${active[Idle]-} ]]; then
    if ((idle_start==0)); then idle_start=$now; fi
  else idle_start=0
  fi
  idle_for=$((idle_start ? now-idle_start : 0))
  for event in "${events[@]}"; do
    active[$event]=1
    guard_until=$((now+GUARD_HOLD))
  done
  guard_active=$((now<guard_until))
  worried=0
  if [[ -s $B/forecast.csv ]]; then
    IFS=, read -r stamp state _ < "$B/forecast.csv"
    if [[ $state == Risk ]] && ((now>=stamp && now-stamp<=3*INTERVAL+5)); then
      worried=1
      active[Forecast]=1
    fi
  fi
  mood=$(choose_mood)
  for flag in "${!active[@]}"; do
    if [[ $flag != Idle && ! ${previous[$flag]-} ]]; then
      case "$flag" in
        CPU) detail="$cpu% >= $CPU_LIMIT%" ;;
        RAM) detail="$ram% >= $RAM_LIMIT%" ;;
        Disk) detail="$disk% free < $DISK_FREE_MIN%" ;;
        Load) detail="$load on $cores CPUs at $LOAD_PER_CORE per core" ;;
        Heat) detail="$temp C >= $TEMP_LIMIT C" ;;
        Tasks) detail="$tasks >= $TASK_LIMIT" ;;
        Forecast) detail="Possible threshold crossing within 30 min" ;;
        TCP_unavailable) detail="Cannot read TCP table" ;;
        TCP_*) detail="New listening TCP port ${flag#TCP_}" ;;
        Script_in_watch) detail="Shell script appeared in watch/" ;;
        *) detail="Check watch/keeper.txt against baseline" ;;
      esac
      echo "$now|$flag|$detail" >> "$C/alerts.log"
    fi
  done
  previous=()
  for flag in "${!active[@]}"; do previous[$flag]=1; done
  echo "$now,$cpu,$ram,$disk,$net,$load,$cores,$temp,$tasks,$mood,$rxrate,$txrate,$idle_for,$guard_active" >> "$history"
  echo "$now $mood CPU=$cpu RAM=$ram free=$disk"
  [[ ${1:-} != --once ]] || break
  sleep "$INTERVAL"
done
