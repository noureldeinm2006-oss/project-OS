# Fanar | SysPet

Operating Systems · Project 12 · Three-person team · Ubuntu Linux and WSL

An ASCII lantern reacts to the Linux environment. Bash records metrics and defensive events. Two awk time windows forecast 30 minutes ahead. HTML, CSS and JavaScript display the readings and the last hour. Python's standard library serves a fixed list of files. No database, Node runtime, external fonts or web framework is needed for deployment.

## Windows with Ubuntu installed

1. Extract all files to a new writable folder. Open the folder containing run-local.sh and double-click START_FANAR.cmd. Use your regular Windows account.
2. Wait for "Fanar is ready". The launcher attempts to open http://localhost:8080/ in your browser. Keep the terminal open. Stop with Ctrl+C.
3. If the launcher cannot find Ubuntu, open CMD next to START_FANAR.cmd. Run `wsl.exe --list --verbose`. When Ubuntu is your default distribution, use `wsl.exe bash ./run-local.sh`. Otherwise use the listed name, for example `wsl.exe -d Ubuntu-24.04 --exec /bin/bash ./run-local.sh`.
4. Edit this same extracted folder. Startup creates no second copy. Files from earlier releases stay in their own directories.

See START_HERE.txt for Egyptian Arabic instructions. Open docs/Fanar_Replay.html to replay a recorded test session offline.

## Proposed ownership

| Member | ID | Part and branch | Proposed faces to redraw | Review |
|---|---|---|---|---|
| Youssef Mohamed | 241016539 | Senses, Guard Dog · senses, guard-dog | Tired, Scared, Feverish | Brain |
| Nour El Dein Mohamed | 241016883 | Face, local startup and report · face | Happy, Sleeping | Senses, Guard Dog |
| Youssef Ahmed Mohamed Ismail | 241015925 | Prediction and validation · brain | Hungry, Worried | Face |

The current ASCII faces are starting sketches. Replace each with an original student drawing and update the table with the actual artist. Register the name and sketch with the TA first. Do not claim the registration or experiments before doing them. Everyone must understand all four parts.

## Ubuntu quick start

Run this command inside the directory containing run-local.sh. Use your regular Linux account.

```bash
bash run-local.sh
```

Open http://localhost:8080/ for the dashboard and http://localhost:8080/report.html for the report. A learning band lasts at least 60 seconds and 8 samples. Stop with Ctrl+C. Logs remain in data/. If port 8080 is busy, use `PET_PORT=8090 bash run-local.sh` and open the printed address.

Linux needs Bash 4.3+, awk, coreutils, flock, Linux procfs and Python 3.9+. Ubuntu supplies these tools through `sudo apt install bash mawk coreutils util-linux python3` if needed. Use a second terminal in the same folder to watch `tail -f data/collector/history.csv`. In Windows you can open CMD in the same folder and type `wsl.exe` to enter the default Ubuntu environment.

## What runs

- `common.sh` parses numeric settings. `config.env` supplies trial values. After editing, stop with Ctrl+C then run `bash run-local.sh`. Refresh the browser after a web change.
- `collector/run.sh` reads changes in /proc/stat and /proc/net/dev over elapsed time, memory from /proc/meminfo, task count and load from /proc/loadavg, space available on the data filesystem from df, and a recognised CPU sensor from /sys if accessible. CPU includes all logical processors. Traffic excludes loopback. Low activity is an estimate, not keyboard monitoring.
- `collector/rules.sh` returns every active condition but selects one winning mood. A threshold alert logs only on entry. Clearing it and crossing again creates a new entry. See DESIGN.md for priority.
- `guard/check.sh` compares a trusted first-run SHA-256 against watch/keeper.txt, compares listening TCP ports with the prior sample and detects .sh files in watch/. A new port is a signal for review. The first snapshot sets the baseline. TCP port numbers are deduplicated across IPv4/IPv6 and interfaces. Short-lived changes between samples may be missed. Restore the file from a trusted copy if it changes. Do not replace the baseline until the change has been verified.
- `brain/run.sh` and `brain/predict.awk` analyse up to ten minutes of contiguous data. A gap longer than 3 intervals + 5 s restarts learning. They compare CPU, RAM and disk free averages of the older and newer halves and project the recent mean forward from its mean timestamp. Small changes below 0.5 percentage points for CPU/RAM or 0.05 for disk are ignored for risk. First projected crossing wins in CPU, RAM, disk order. Stable shows CPU as context. Values are clamped to 0–100. A transient spike can cause a false alarm. The collector uses a fresh prediction on its next sample. Stale predictions cannot trigger Worried.
- `web/server.py` serves only listed routes. `web/app.js` polls every 2.5 s. It computes the one-hour report in the browser using sample timestamps and ignores missing sensor values in averages. Times use the browser clock. The main chart covers ten minutes. Only the latest 1 MiB per log is served. If alerts exceed this in one hour the report shows the available tail. Monitoring files grow on disk. Archive them between experiments after stopping the program.
- `run-local.sh` checks dependencies, locks the data directory, launches three processes and stops them on exit. The web server listens on loopback. The processes share the user account. CPU, memory, network and tasks use Linux counters. On WSL the data drive can be a Windows filesystem. Record where you ran each experiment.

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
read -rp "Your 9-digit student ID: " sid
bash scripts/diary.sh "$sid" idle
bash scripts/diary.sh "$sid" cpu
bash scripts/diary.sh "$sid" disk
bash scripts/diary.sh "$sid" memory
bash scripts/calibrate.sh evidence/stress-diary/"$sid"/*/history.csv
bash scripts/check-forecast.sh
```

The CPU task uses one logical core for 120 seconds. On four vCPUs it may add about 25 percentage points overall. The disk task temporarily allocates 1 GiB on the data filesystem for 45 seconds if over 3 GiB is available. Confirm that the physical host also has space. The memory task waits while you open a few applications and take a screenshot. Close the apps afterwards. Compare real ranges, select defensible thresholds, update DESIGN.md and repeat to capture mood changes. Keep the program running for at least 30 minutes after a forecast to compare with reality.

For a quick live Scared demo, create a new empty file in watch/ with `demo=$(mktemp --suffix=.sh watch/demo.XXXXXX)`. Wait two samples and check the alert. Remove that file with `rm -- "$demo"` in the same terminal. After the 30-second hold expires, the next highest active rule wins. The guard never runs the file.

## Validation

```bash
bash tests/guard.sh
bash tests/test.sh
bash tests/local-smoke.sh
node tests/ui.cjs
```

The guard test checks network fixtures and symlinks. The second uses isolated temporary files, synthetic rule inputs and live Linux counters. The third launches an isolated local run with curl and Python 3, verifies a live guard event and checks recovery. The fourth is an optional Node 18+ logic check with a DOM stand-in, not a browser screenshot. See docs/VALIDATION.md. The quiz in docs/Fanar_Quiz.html opens offline.

## Before assessment

Read DESIGN.md and AI_LOG.md. Record your own decisions, three real bug stories and each member’s experiments under evidence/. Follow docs/TEAM.md for branch workflow. Share your repository with the TA from stage one and bring commit and review history. The source archive contains no fabricated repository, experiments or screenshots. Week 14 is the last week for submission and attendance.
