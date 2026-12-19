#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
source "$ROOT/common.sh"
mkdir -p "$B"
last=0
while :; do
  if [[ -s $C/history.csv ]]; then
    tail -n 605 "$C/history.csv" | awk -F, -v start="$(($(date +%s)-600))" 'NF==14 && $1+0>=start' |
      awk -v cpu="$CPU_LIMIT" -v ram="$RAM_LIMIT" -v disk="$DISK_FREE_MIN" \
          -v gap="$((3*INTERVAL+5))" -f "$ROOT/brain/predict.awk" > "$B/forecast.next"
    if [[ -s $B/forecast.next ]]; then
      IFS=, read -r stamp status metric old recent estimate limit _ < "$B/forecast.next"
      if [[ $last != "$stamp" ]]; then
        mv "$B/forecast.next" "$B/forecast.csv"
        cat "$B/forecast.csv" >> "$B/predictions.csv"
        echo "$status | $metric means $old -> $recent | +30 min $estimate% | limit $limit%"
        last=$stamp
      fi
    fi
  fi
  [[ ${1:-} != --once ]] || break
  # Check for the first sample quickly, even with a long logging interval.
  if (( last == 0 || last < ${FANAR_STARTED:-0} )); then sleep 1; else sleep "$INTERVAL"; fi
done
