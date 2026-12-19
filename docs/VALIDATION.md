# Validation record for the provided reference

Tests performed on a separate Linux execution environment. No readings here count as a team diary.

- Live collector produced timestamped CSV rows. The local brain moved from Learning to Stable. Missing CPU sensor produced NA.
- Bash tests exercised seven priorities, threshold equality, a missing sensor, a new TCP listener, file modification and deletion, single alerts over multiple samples, three projected risks, stable data and a time gap.
- Node tested the seven faces, most recent five alerts, identity, forecast, exact one-hour filtering, mean calculation, missing temperature and mood counts with a DOM stand-in.
- Local HTTP requests returned 200 for both pages, static assets and public data. Requests for .env and config.env returned 404.
- Local startup was exercised on Linux with real sampling, a new file in watch/, one guard alert and a return to normal. Tests use temporary directories.

## Checks for the team
Run bash tests/test.sh and bash tests/local-smoke.sh. The HTTP smoke test uses curl, available with sudo apt install curl. After starting the application, compare df -Pk data, free -m, cat /proc/loadavg and ss -ltn with the displayed readings. Check the Windows launcher and browser, run each stress experiment, and assess forecasts with your own history. The Windows batch launcher and visual layout require verification on your computer.

## Offline replay
Fanar_Replay.html contains a separate Linux recording of 34 samples over 67 seconds using a two-second interval and a ten-second guard hold. Never submit the replay as a personal experiment.
