#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
WATCH="$tmp/watch" PROC="$tmp/proc" C="$tmp/cache"
mkdir -p "$WATCH" "$PROC/net" "$C"
cp watch/keeper.txt "$WATCH"
source guard/check.sh
expect_events() {
  check_guard
  [[ "${events[*]}" == "$1" ]] || { printf 'Expected [%s], got [%s]\n' "$1" "${events[*]}" >&2; exit 1; }
}
echo '0: 0100007F:1F90 00000000:0000 0A' > "$PROC/net/tcp"
expect_events ""
cp "$PROC/net/tcp" "$PROC/net/tcp6"
echo '1: 00000000000000000000000000000000:2382 00000000000000000000000000000000:01BB 01' >> "$PROC/net/tcp6"
expect_events ""
echo '2: 00000000000000000000000000000000:2382 00000000000000000000000000000000:0000 0A' >> "$PROC/net/tcp6"
expect_events TCP_9090
expect_events ""
mv "$WATCH/keeper.txt" "$tmp/saved"
ln -s "$tmp/saved" "$WATCH/keeper.txt"
expect_events File_missing
rm "$WATCH/keeper.txt"
mv "$tmp/saved" "$WATCH/keeper.txt"
rm "$PROC/net/tcp"
expect_events TCP_unavailable
echo 'PASS guard baseline, IPv4/IPv6 deduplication, listener state, symlink and missing TCP data'
