#!/usr/bin/env bash
# One entry point for Ubuntu and Windows Subsystem for Linux.
set -euo pipefail
cd "$(dirname "$0")"
umask 077
for tool in python3 awk flock sha256sum df; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. Check START_HERE.txt." >&2; exit 1; }
done
[[ -r /proc/stat && -r /proc/meminfo ]] || { echo 'Start this project inside Linux or WSL.' >&2; exit 1; }
export DATA=${DATA:-"$PWD/data"}
export PET_PORT=${PET_PORT:-8080}
[[ $PET_PORT =~ ^[1-9][0-9]{0,4}$ ]] && ((PET_PORT<=65535)) || { echo 'Invalid PET_PORT.' >&2; exit 1; }
mkdir -p "$DATA/collector" "$DATA/brain"
exec 9>"$DATA/.fanar.lock"
flock -n 9 || { echo 'Fanar is already running for this folder.' >&2; exit 1; }
url="http://localhost:$PET_PORT/"
python3 - "$PET_PORT" <<'PY'
import socket,sys
with socket.socket() as s:
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        s.bind(('127.0.0.1',int(sys.argv[1])))
    except OSError as err:
        print("Cannot open port",sys.argv[1],err)
        sys.exit("Try another port with PET_PORT=8090 bash run-local.sh")
PY
pids=()
cleanup() {
  trap - EXIT INT TERM HUP
  if (( ${#pids[@]} )); then
    kill "${pids[@]}" 2>/dev/null || true
    wait || true
  fi
}
trap cleanup EXIT
trap 'exit 0' INT TERM HUP
started=$(date +%s)
python3 -B web/server.py 9>&- & pids+=("$!")
bash collector/run.sh 9>&- & pids+=("$!")
FANAR_STARTED="$started" bash brain/run.sh 9>&- & pids+=("$!")
echo "Starting Fanar. Waiting for fresh readings..."
python3 -B scripts/wait-ready.py "$PET_PORT" "$started" "${pids[@]}"
echo "Fanar is ready. Dashboard $url"
echo "Report ${url}report.html"
echo "Keep this terminal open. Press Ctrl+C here to stop."
if [[ -n ${WSL_DISTRO_NAME:-} ]] && command -v cmd.exe >/dev/null; then
  (cd /mnt/c && cmd.exe /d /c start "" "$url" 9>&-) >/dev/null 2>&1 || true
fi
wait -n "${pids[@]}" || true
echo "A process stopped. See the messages above. Stopping Fanar." >&2
exit 1
