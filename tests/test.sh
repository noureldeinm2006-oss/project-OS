#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export DATA="$sandbox/data" WATCH="$sandbox/watch" CONFIG="$sandbox/config"
mkdir -p "$WATCH"
cp watch/keeper.txt "$WATCH"
cp config.env "$CONFIG"
source common.sh
source collector/rules.sh
source guard/check.sh
declare -A active=()
guard_active=0 worried=0 idle_for=0
expect() { [[ "$1" == "$2" ]] || { echo "FAIL: got $1, expected $2" >&2; exit 1; }; }
expect "$(choose_mood)" Happy
idle_for=$IDLE_SECONDS; expect "$(choose_mood)" Sleeping
worried=1; expect "$(choose_mood)" Worried
active[CPU]=1; expect "$(choose_mood)" Tired
active[Disk]=1; expect "$(choose_mood)" Hungry
active[Tasks]=1; expect "$(choose_mood)" Feverish
guard_active=1; expect "$(choose_mood)" Scared
cpu=$CPU_LIMIT ram=$RAM_LIMIT disk=$DISK_FREE_MIN net=99999999 load=0 cores=2 temp=NA tasks=$TASK_LIMIT
expect "$(conditions | head -3 | paste -sd,)" CPU,RAM,Tasks
temp=$TEMP_LIMIT; expect "$(conditions | grep Heat)" Heat
echo 'PASS seven moods, simultaneous alarms and threshold equality'
predict() {
  awk -v mode="$1" 'BEGIN{for(i=0;i<=12;i++){
    t=100+5*i; if(mode=="gap" && i>9)t+=100
    print t "," (mode=="cpu"?10+i:10) "," (mode=="ram"?30+i:20) "," (mode=="disk"?30-i:30) ",0,0,2,NA,40,Happy,0,0,0,0"
  }}' | awk -v cpu=70 -v ram=85 -v disk=15 -v gap=20 -f brain/predict.awk | cut -d, -f2,3
}
expect "$(predict flat)" Stable,CPU
expect "$(predict cpu)" Risk,CPU
expect "$(predict ram)" Risk,RAM
expect "$(predict disk)" Risk,Disk_free
expect "$(predict gap)" Learning,None
echo 'PASS stable and rising CPU/RAM, falling free disk, gap reset'
mkdir -p "$C" "$B"
PROC="$sandbox/proc"
mkdir -p "$PROC/net"
touch "$PROC/net/tcp"
check_guard
expect "${#events[@]}" 0
echo '0: 0100007F:1F90 00000000:0000 0A' > "$PROC/net/tcp"
check_guard; expect "${events[0]}" TCP_8080
check_guard; expect "${#events[@]}" 0
echo change >> "$WATCH/keeper.txt"; check_guard; expect "${events[0]}" File_changed
rm "$WATCH/keeper.txt"; check_guard; expect "${events[0]}" File_missing
echo 'PASS new TCP listener, duplicate suppression, integrity and deletion'
unset PROC
sed -i 's/^INTERVAL=.*/INTERVAL=1/' "$CONFIG"
bash collector/run.sh > "$sandbox/run.log" & pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -rf "$sandbox"' EXIT
sleep 3.6
kill "$pid"; wait "$pid" || true
trap 'rm -rf "$sandbox"' EXIT
expect "$(grep -c '|File_missing|' "$C/alerts.log")" 1
expect "$(tail -1 "$C/history.csv" | cut -d, -f10)" Scared
awk -F, 'NF!=14{exit 1}END{if(NR<3)exit 1}' "$C/history.csv"
bash brain/run.sh --once
expect "$(cut -d, -f2 "$B/forecast.csv")" Learning
echo 'PASS real Linux collector, CSV, one alert per crossing and brain handoff'
