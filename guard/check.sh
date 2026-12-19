#!/usr/bin/env bash
# Local observations only. A new listener is a change, not proof of an attack.
ports() {
  local f
  for f in "$PROC/net/tcp" "$PROC/net/tcp6"; do
    [[ -r $f ]] || continue
    awk '$4=="0A" {split($2,a,":"); print a[2]}' "$f"
  done | sort -u
}
check_guard() {
  local now_hash port
  events=()
  if [[ -f $WATCH/keeper.txt && ! -L $WATCH/keeper.txt && -r $WATCH/keeper.txt ]]; then
    now_hash=$(sha256sum < "$WATCH/keeper.txt" | cut -d' ' -f1)
    if [[ ! -s $C/keeper.sha256 ]]; then
      echo "$now_hash" > "$C/keeper.sha256"
    elif [[ $now_hash != "$(cat "$C/keeper.sha256")" ]]; then
      events+=("File_changed")
    fi
  else
    events+=("File_missing")
  fi
  if [[ -r $PROC/net/tcp ]]; then
    ports > "$C/ports.next"
    if [[ -f $C/ports.prev ]]; then
      while read -r port; do
        [[ $port =~ ^[[:xdigit:]]{4}$ ]] && events+=("TCP_$((16#$port))")
      done < <(comm -13 "$C/ports.prev" "$C/ports.next")
    fi
    mv "$C/ports.next" "$C/ports.prev"
  else
    events+=("TCP_unavailable")
  fi
  # Additional signal for environments with isolated networking.
  if compgen -G "$WATCH/*.sh" >/dev/null; then events+=("Script_in_watch"); fi
}
