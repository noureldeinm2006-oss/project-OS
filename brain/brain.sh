#!/usr/bin/env bash
# brain/brain.sh - predict mood ~30 min ahead from recorded history

HISTORY_FILE="${1:-data/history.csv}"
OUT_FILE="${2:-data/prediction.txt}"

# Thresholds (align these with DESIGN.md and config.env)
CPU_WARN=70
MEM_WARN=80
DISK_WARN=85

if [[ ! -f "$HISTORY_FILE" ]] || [[ $(wc -l < "$HISTORY_FILE") -lt 2 ]]; then
  msg="mood=happy | reason=Not enough history yet to predict 30m ahead"
  printf '%s\n' "$msg" | tee "$OUT_FILE"
  exit 0
fi

# Columns expected: col1=timestamp, col2=cpu, col3=mem, col4=disk, col5=extra
awk -F',' -v cpu_w="$CPU_WARN" -v mem_w="$MEM_WARN" -v disk_w="$DISK_WARN" '
NR > 1 && NF >= 4 {
  n++
  cpu[n]  = $2 + 0
  mem[n]  = $3 + 0
  disk[n] = $4 + 0
}
END {
  if (n == 0) {
    print "mood=happy | reason=No valid metric rows found"
    exit
  }

  # Use up to the last 10 readings for recent average and trend
  start = (n > 10) ? (n - 9) : 1
  count = n - start + 1

  sum_cpu = 0; sum_mem = 0; max_disk = 0
  for (i = start; i <= n; i++) {
    sum_cpu += cpu[i]
    sum_mem += mem[i]
    if (disk[i] > max_disk) max_disk = disk[i]
  }

  avg_cpu = sum_cpu / count
  avg_mem = sum_mem / count

  # Simple slope/delta between first and last sample in the recent window
  cpu_delta = (count > 1) ? (cpu[n] - cpu[start]) : 0
  mem_delta = (count > 1) ? (mem[n] - mem[start]) : 0

  # Project ~30 minutes ahead using recent delta
  proj_cpu = cpu[n] + cpu_delta
  proj_mem = mem[n] + mem_delta

  if (proj_cpu >= cpu_w || avg_cpu >= cpu_w * 0.85) {
    printf "mood=worried | reason=CPU trending up (now %.1f%%, avg %.1f%%, projected %.1f%% >= %d%%)\n",
           cpu[n], avg_cpu, proj_cpu, cpu_w
  } else if (proj_mem >= mem_w || avg_mem >= mem_w * 0.9) {
    printf "mood=worried | reason=Memory trending up (now %.1f%%, avg %.1f%%, projected %.1f%% >= %d%%)\n",
           mem[n], avg_mem, proj_mem, mem_w
  } else if (max_disk >= disk_w) {
    printf "mood=worried | reason=Disk usage high (%.1f%% >= %d%%)\n", max_disk, disk_w
  } else {
    printf "mood=happy | reason=Metrics steady and below warning thresholds (avg CPU %.1f%%, avg MEM %.1f%%)\n",
           avg_cpu, avg_mem
  }
}
' "$HISTORY_FILE" | tee "$OUT_FILE"
