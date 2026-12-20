#!/usr/bin/env bash
# Synthetic fixture only. No workload, collector or student files are used.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts" "$tmp/data/collector"
cp scripts/{diary,calibrate}.sh "$tmp/scripts/"
cp config.env "$tmp/"
cd "$tmp"
printf 'fixture,5,local\n' > data/collector/source.csv
: > data/collector/alerts.log
printf 'time,cpu,ram,disk_free,net_kib,load1,cores,temp_c,tasks,mood,rx_kib,tx_kib,idle_s,guard\n' > data/collector/history.csv
for i in {0..5}; do
  echo "$(($(date +%s)+i)),1,2,50,0,0,2,NA,50,Happy,0,0,0,0" >> data/collector/history.csv
done
description='Fixture only - Python 3 memory allocation'
printf '%s\n\n' "$description" | bash scripts/diary.sh 000000000 memory > output.txt
actual=$(grep '^Action ' evidence/stress-diary/000000000/memory-*/record.txt)
echo "Expected Action $description"
echo "Recorded $actual"
[[ "$actual" == "Action $description" ]] || { echo 'FAIL workload description mismatch'; exit 1; }
echo 'PASS memory diary preserves the supplied description'
