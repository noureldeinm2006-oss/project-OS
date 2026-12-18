Operating Systems · Project 12

| Youssef Mohamed | 241016539 |
| Nour El Dein Mohamed | 241016883 |
| Youssef Ahmed Mohamed Ismail | 241015925 |

The current ASCII faces are starting sketches. Replace each with an original student drawing and update the table with the actual artist. Register the name and sketch with the TA first. Do not claim the registration or experiments before doing them. Everyone must understand all four parts.

## Ubuntu VM quick start

Use a normal Linux account inside the VM. Keep the project under your home directory on a Linux filesystem. Use Docker Engine with Compose v2 in the VM. Open the browser inside that same VM. The monitor measures the guest, not the laptop hosting the VM.

```bash
cd SysPet
docker --version
docker compose version
bash setup.sh
docker compose up --build
```

Open http://127.0.0.1:8080/ and http://127.0.0.1:8080/report.html. Wait for two samples. The first trend needs at least 60 s and 8 readings. Use Ctrl+C to stop foreground mode, then `docker compose down`. Logs survive in data/. From a second terminal, use `docker compose ps`, `docker compose logs --tail 20`, or `tail -f data/collector/history.csv`.

For a clean-start check run `bash tests/compose-smoke.sh` instead of the foreground command. It starts the three services, checks fresh files, pages, read-only roots and non-root users, then leaves them running. Requires curl. Subsequent demos can use `docker compose up`.

If your Ubuntu image has no Docker, install Docker Engine with the Compose plugin using the Ubuntu instructions at https://docs.docker.com/engine/install/ubuntu/ . If Docker commands need sudo, keep setup unprivileged and prefix the Docker commands only. Never run two collectors in the same directory.

### Linux fallback for development

```bash
bash run-local.sh
```

Needs Bash 4.3+, awk, coreutils, Linux procfs and Python 3.9+. Stop with Ctrl+C before starting Compose. Local mode is for development only. The assessed demo uses Docker. Local mode reads PET_PORT from your shell, not .env.

## What runs

- `common.sh` parses numeric settings. `config.env` supplies trial values. After editing, run `docker compose up -d --build --force-recreate`. Refresh the browser after a web change.
- `collector/run.sh` reads changes in /proc/stat and /proc/net/dev over elapsed time, memory from /proc/meminfo, task count and load from /proc/loadavg, space available on the data filesystem from df, and a recognised CPU sensor from /sys if accessible. CPU includes all logical processors. Traffic excludes loopback. Low activity is an estimate, not keyboard monitoring.
- `collector/rules.sh` returns every active condition but selects one winning mood. A threshold alert logs only on entry. Clearing it and crossing again creates a new entry. See DESIGN.md for priority.
- `guard/check.sh` compares a trusted first-run SHA-256 against watch/keeper.txt, compares listening TCP ports with the prior sample and detects .sh files in watch/. A new port is a signal for review. The first snapshot sets the baseline. TCP port numbers are deduplicated across IPv4/IPv6 and interfaces. Short-lived changes between samples may be missed. Restore the file from a trusted copy if it changes. Do not replace the baseline until the change has been verified.
- `brain/run.sh` and `brain/predict.awk` analyse up to ten minutes of contiguous data. A gap longer than 3 intervals + 5 s restarts learning. They compare CPU, RAM and disk free averages of the older and newer halves and project the recent mean forward from its mean timestamp. Small changes below 0.5 percentage points for CPU/RAM or 0.05 for disk are ignored for risk. First projected crossing wins in CPU, RAM, disk order. Stable shows CPU as context. Values are clamped to 0–100. A transient spike can cause a false alarm. The collector uses a fresh prediction on its next sample. Stale predictions cannot trigger Worried.
- `web/server.py` serves only listed routes. `web/app.js` polls every 2.5 s. It computes the one-hour report in the browser using sample timestamps and ignores missing sensor values in averages. Times use the browser clock. The main chart covers ten minutes. Only the latest 1 MiB per log is served. If alerts exceed this in one hour the report shows the available tail. Monitoring files grow on disk. Archive them between experiments with the stack stopped.
- All three services drop capabilities, use read-only root filesystems and run under the UID/GID copied by setup.sh. Each writer can write only its own data directory. The brain has no network. The collector uses host networking inside the Linux VM to read its local TCP and network tables. The UI publishes on loopback. `bash setup.sh bridge --replace` limits network visibility to the collector namespace. Use host mode for the Linux VM demo.

## File formats

| Path | Fields |
|---|---|
| data/collector/history.csv | Unix time, CPU %, RAM %, disk free %, total KiB/s, 1-min load, cores, °C or NA, tasks, mood, RX KiB/s, TX KiB/s, idle seconds, guard 0/1 |
| data/collector/alerts.log | Unix time, event, detail separated by pipes |
| data/collector/source.csv | username@hostname, sampling interval, network scope |
| data/brain/forecast.csv | time, state, metric, older mean, recent mean, projected %, limit, count, span in seconds |
| data/brain/predictions.csv | Appended forecast rows without header |

A learner writes zero placeholders before sufficient samples. The dashboard hides them. Do not use Learning rows to score forecasts.

## Team experiments and demo

Run these from a second terminal. Each member uses their own ID and machine. Keep the dashboard visible for screenshots.

```bash
bash scripts/diary.sh 241016539 idle
bash scripts/diary.sh 241016539 cpu
bash scripts/diary.sh 241016539 disk
bash scripts/diary.sh 241016539 memory
bash scripts/calibrate.sh evidence/stress-diary/241016539/*/history.csv
bash scripts/check-forecast.sh
```

The CPU task uses one logical core for 120 seconds. On four vCPUs it may add about 25 percentage points overall. The disk task temporarily allocates 1 GiB on the data filesystem for 45 seconds if over 3 GiB is available. Confirm that the physical host also has space. The memory task waits while you open a few applications and take a screenshot. Close the apps afterwards. Compare real ranges, select defensible thresholds, update DESIGN.md and repeat to capture mood changes. Keep the VM running for at least 30 minutes after a forecast to compare with reality.

For a quick live Scared demo, create a new empty file in watch/ with `demo=$(mktemp --suffix=.sh watch/demo.XXXXXX)`. Wait two samples and check the alert. Remove that file with `rm -- "$demo"` in the same terminal. After the 30-second hold expires, the next highest active rule wins. The guard never runs the file.

## Validation

```bash
bash tests/test.sh
bash tests/local-smoke.sh
node tests/ui.cjs
bash tests/compose-smoke.sh
```

The first uses isolated temporary files, synthetic rule inputs and live Linux counters. The second launches an isolated local stack with curl and Python 3, verifies a live guard event and checks recovery. The third is an optional Node 18+ logic check with a DOM stand-in, not a browser screenshot. The fourth is the real Docker check. See docs/VALIDATION.md. The quiz in docs/Fanar_Quiz.html opens offline.

## Before assessment

Read DESIGN.md and AI_LOG.md. Record your own decisions, three real bug stories and each member’s experiments under evidence/. Follow docs/TEAM.md for branch workflow. Share your repository with the TA from stage one and bring commit and review history. The source archive contains no fabricated repository, experiments or screenshots. Week 14 is the last week for submission and attendance.
