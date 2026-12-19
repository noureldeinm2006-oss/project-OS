#!/usr/bin/env bash
# Called after ROOT is set. Treat config as data, never as executable shell code.
export LC_ALL=C
DATA=${DATA:-"$ROOT/data"}
WATCH=${WATCH:-"$ROOT/watch"}
C="$DATA/collector"
B="$DATA/brain"
declare -A seen=()
while IFS='=' read -r key val || [[ -n "$key" ]]; do
  case "$key" in
    ''|'#'*) continue ;;
    INTERVAL|TASK_LIMIT|IDLE_SECONDS|GUARD_HOLD) pattern='^[1-9][0-9]{0,6}$' ;;
    CPU_LIMIT|RAM_LIMIT|DISK_FREE_MIN|IDLE_CPU|TEMP_LIMIT|IDLE_NET|LOAD_PER_CORE) pattern='^(0|[1-9][0-9]{0,6})([.][0-9]+)?$' ;;
    *) echo "Unknown setting $key" >&2; exit 1 ;;
  esac
  [[ $val =~ $pattern ]] || { echo "Invalid $key" >&2; exit 1; }
  printf -v "$key" '%s' "$val"
  seen[$key]=1
done < "${CONFIG:-$ROOT/config.env}"
[[ ${#seen[@]} == 11 ]] || { echo 'Missing settings' >&2; exit 1; }
