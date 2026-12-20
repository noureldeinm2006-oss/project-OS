# Bugs and execution issues

| Case | Symptom | First hypothesis | Actual cause | Fix and commit | Retest result |
|---|---|---|---|---|---|
| 1 | Disk stress test failed | Insufficient disk space | fallocate unsupported on WSL mounted filesystem | Replaced fallocate with dd (5703b3d) | PASS - 1 GiB allocated and removed |
| 2 | Memory stress command failed | Python was missing | python3 unavailable in Windows CMD | Executed Python through WSL | PASS - RAM reached 7.82% |
| 3 | UI test failed to start | JavaScript error | Node.js was not installed | Installed Node.js | PASS - All UI checks passed |
| 4 | Automated tests failed | Threshold calculation issue suspected | GNU AWK reserves the name load | Renamed load to loadavg (8bdabac) | PASS - All tests in tests/test.sh passed |
Cases 2 and 3 are environment issues, not source code bugs.

Screenshots and personal logs are kept privately for TA review.
