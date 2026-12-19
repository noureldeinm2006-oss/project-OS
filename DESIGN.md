# Fanar / فنّار — design proposal

Status: draft before implementation. Register a name and sketch with the TA. The team must review the choices, draw the faces and document its own evidence.

## A. Log format
CSV with a header and Unix seconds. Each field comes from a constrained numeric or token set. No free text or commas in history. These rows can be read by awk, the dashboard and a spreadsheet. Alert lines use a pipe so the detail can contain spaces. Store raw samples locally. The web process reads only selected output files.

## B. Trial limits
Start at 70% CPU, 85% RAM, 1.25 load per logical CPU, 15% disk free, 80 °C and 2500 tasks. Idle means CPU ≤ 5%, network ≤ 8 KiB/s for 180 seconds. These are starting points, not measurements. Each member records idle and busy data, runs scripts/calibrate.sh, and enters actual ranges, chosen thresholds and reasons below. Disk and temperature need a reserve chosen by the team. Never intentionally exhaust the drive or overheat a machine.

| Member and host | Idle range | Stress range | Choice and why | Evidence link |
|---|---|---|---|---|
| pending | | | | |

## C. Personality
Fanar is a little brass lantern that keeps watch over the night shift. A loop, a cap, two eyes, a grille and two feet form its silhouette. It speaks in short first-person sentences. Its antenna blinks when traffic rises. The seven initial face sketches are examples to redraw with your team. See web/moods.js.

       ___
      /   \
     /=====\
    | ^   ^ |
    |   v   |
     \=====/
      /   \

## D. Extra metric
The denominator in field four of /proc/loadavg counts scheduling entities including threads. High task count triggers Feverish even when the VM has no temperature sensor. No sensor means NA. Priority: Scared, Feverish, Hungry, Tired, Worried, Sleeping, Happy. One mood wins. Every active threshold can still generate an alert.

## E. Report and prediction
An HTML report shows a rolling hour, sampled CPU and RAM curves, minimum, mean, maximum, mood counts and alert times. Two adjacent time windows smooth spikes and provide an interpretable 30-minute projection. The estimate assumes the recent rate continues. Compare a forecast to the actual sample 30 minutes later and discuss false alarms in evidence/decisions.md.

## Local execution
One Bash launcher starts the collector, predictor and local web server under the current account. The guard runs inside the collector. The server listens only on 127.0.0.1. A lock prevents two launchers from writing to the same log directory. The browser opens after the app has returned a fresh sample and forecast and served both pages. The original files and generated data stay in the working folder. Under WSL, CPU, memory, load, traffic and task readings come from Linux. Free space is measured on the filesystem holding data/.
