#!/usr/bin/env bash
# Return all simultaneous conditions. Floats are compared in awk.
conditions() {
  awk -v cpu="$cpu" -v ram="$ram" -v disk="$disk" -v temp="$temp" \
      -v tasks="$tasks" -v loadavg="$load" -v n="$cores" -v net="$net" \
      -v a="$CPU_LIMIT" -v b="$RAM_LIMIT" -v d="$DISK_FREE_MIN" \
      -v t="$TEMP_LIMIT" -v k="$TASK_LIMIT" -v l="$LOAD_PER_CORE" \
      -v i="$IDLE_CPU" -v j="$IDLE_NET" 'BEGIN{
    if(cpu>=a) print "CPU"
    if(ram>=b) print "RAM"
    if(disk<d) print "Disk"
    if(temp!="NA" && temp+0>=t) print "Heat"
    if(tasks>=k) print "Tasks"
    if(loadavg>=l*n) print "Load"
    if(cpu<=i && net<=j) print "Idle"
  }'
}
choose_mood() {
  if ((guard_active)); then echo Scared
  elif [[ ${active[Heat]-} || ${active[Tasks]-} ]]; then echo Feverish
  elif [[ ${active[Disk]-} ]]; then echo Hungry
  elif [[ ${active[CPU]-} || ${active[Load]-} || ${active[RAM]-} ]]; then echo Tired
  elif ((worried)); then echo Worried
  elif ((idle_for >= IDLE_SECONDS)); then echo Sleeping
  else echo Happy
  fi
}
