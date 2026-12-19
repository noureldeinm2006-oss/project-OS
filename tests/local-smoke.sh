#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
export CONFIG="$tmp/config.env" WATCH="$tmp/watch" DATA="$tmp/data"
mkdir -p "$WATCH"
cp watch/keeper.txt "$WATCH"
sed 's/^INTERVAL=.*/INTERVAL=1/;s/^GUARD_HOLD=.*/GUARD_HOLD=2/' config.env > "$CONFIG"
export PET_PORT=${TEST_PORT:-18089}
base="http://127.0.0.1:$PET_PORT"
bash run-local.sh > "$tmp/process.log" 2>&1 & parent=$!
cleanup() { kill "$parent" 2>/dev/null || true; wait "$parent" || true; rm -rf "$tmp"; }
trap cleanup EXIT
sleep 3
kill -0 "$parent"
curl -fsS "$base/" | grep -q 'System mood'
curl -fsS "$base/report.html" | grep -q 'Last hour'
curl -fsS "$base/forecast.csv" | grep -q 'Learning'
curl -fsS "$base/history.csv" | grep -q 'time,cpu,ram'
test "$(curl -s -o /dev/null -w '%{http_code}' "$base/config.env")" = 404
touch "$WATCH/trial.sh"
sleep 3
curl -fsS "$base/history.csv" | tail -1 | grep -q ',Scared,'
test "$(curl -fsS "$base/alerts.log" | grep -c Script_in_watch)" = 1
rm "$WATCH/trial.sh"
sleep 4
if curl -fsS "$base/history.csv" | tail -1 | grep -q ',Scared,'; then
  echo 'Check the current security alerts for another event.'
  exit 1
fi
echo 'PASS local HTTP, live feed, forecast, guard trigger, single alert and recovery'
