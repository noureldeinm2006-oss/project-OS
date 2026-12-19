"""Check both pages and fresh rows from the collector and brain on loopback."""
import os
import sys
import time
import urllib.request

port, start = map(int, sys.argv[1:3])
client = urllib.request.build_opener(urllib.request.ProxyHandler({}))

def get(name):
    with client.open(f"http://127.0.0.1:{port}/{name}", timeout=2) as response:
        return response.read().decode()

def fresh(name, count):
    lines = get(name).splitlines()
    if not lines:
        return False
    fields = lines[-1].split(",")
    return len(fields) == count and fields[0].isdigit() and int(fields[0]) >= start

deadline = time.monotonic() + 65
while time.monotonic() < deadline:
    for pid in sys.argv[3:]:
        try:
            os.kill(int(pid), 0)
        except ProcessLookupError:
            raise SystemExit("One of the Fanar processes stopped. Read the error above.")
    try:
        if (fresh("history.csv", 14) and fresh("forecast.csv", 9)
                and "System mood" in get("") and "Last hour" in get("report.html")):
            print("Ready: collector, brain, dashboard and report.")
            break
    except OSError:
        pass
    time.sleep(1)
else:
    raise SystemExit("Fanar did not return fresh readings within 65 seconds.")
