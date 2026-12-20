#!/usr/bin/env bash
# Run inside your Ubuntu VM, next to a running collector.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
id=${1:-}
mode=${2:-}
[[ $id =~ ^[0-9]{9}$ ]] || { echo 'Use: bash scripts/diary.sh STUDENT_ID idle|cpu|disk|memory'; exit 1; }
history=data/collector/history.csv
[[ -s $history ]] || { echo 'Start SysPet and wait for a reading first.'; exit 1; }
interval=$(cut -d, -f2 data/collector/source.csv)
last=$(tail -1 "$history" | cut -d, -f1)
[[ $last =~ ^[0-9]+$ ]] && (( $(date +%s)-last < interval*3+5 )) || { echo 'No recent samples.'; exit 1; }
case $mode in
  idle) cmd='Leave the VM idle for 90 s' ;;
  cpu) cmd='timeout 120s yes > /dev/null' ;;
  disk) cmd='dd if=/dev/zero bs=1M count=1024 of=<temporary-file-on-data-filesystem> then remove it after 45 seconds'
        [[ $(df -Pk data | awk 'NR==2{print $4}') -gt 3145728 ]] || { echo 'Need over 3 GiB available.'; exit 1; }
        command -v dd >/dev/null ;;
  memory)
        echo 'Describe the memory workload, then run it in another terminal when recording starts.'
        read -r -p 'Memory command or application (logged only): ' cmd
        [[ $cmd =~ [^[:space:]] ]] || { echo 'A workload description is required.'; exit 1; }
        ;;
  *) echo 'Choose idle, cpu, disk or memory.'; exit 1 ;;
esac
start=$(date +%s)
folder="evidence/stress-diary/$id/$mode-$start"
mkdir -p "$folder"
cp config.env "$folder/limits.env"
printf 'Member %s\nSystem %s@%s\nStart %s (%s)\nAction %s\n' "$id" "$(id -un)" "$(uname -n)" "$(date -Is)" "$start" "$cmd" | tee "$folder/record.txt"
echo 'Save a screenshot of the dashboard during the test. Keep identity and time in view.'
tmp=''
cleanup() { if [[ -n $tmp ]]; then rm -f -- "$tmp"; fi; }
trap cleanup EXIT
case $mode in
  idle) sleep 90 ;;
  cpu) timeout 120s yes >/dev/null || [[ $? == 124 ]] ;;
  disk) tmp=$(mktemp data/fanar.XXXXXX)
        echo "File $tmp" >> "$folder/record.txt"
        dd if=/dev/zero bs=1M count=1024 of="$tmp"; sleep 45; cleanup; tmp='' ;;
  memory) read -r -p 'Run the workload now. After several samples and a screenshot, press Enter. ' ;;
esac
end=$(date +%s)
printf 'End %s (%s)\n' "$(date -Is)" "$end" | tee -a "$folder/record.txt"
awk -F, -v a="$start" -v b="$end" 'NR==1 || ($1>=a && $1<=b)' "$history" > "$folder/history.csv"
awk -F'|' -v a="$start" -v b="$end" '$1>=a && $1<=b' data/collector/alerts.log > "$folder/alerts.log"
if [[ -f data/brain/predictions.csv ]]; then
  awk -F, -v a="$start" -v b="$end" '$1>=a && $1<=b' data/brain/predictions.csv > "$folder/predictions.csv"
fi
echo 'Describe the change and why. List apps used for the memory test. Add your screenshot here.' >> "$folder/record.txt"
echo "$folder"
bash scripts/calibrate.sh "$folder/history.csv"
if (( $(wc -l < "$folder/history.csv") < 2 )); then echo 'No matching samples. Check the collector and repeat.'; exit 1; fi
