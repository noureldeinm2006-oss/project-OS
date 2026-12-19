# Team workflow

The shared repository is [project-OS](https://github.com/noureldeinm2006-oss/project-OS). Give the TA the repository URL and keep private experiment evidence separate.

1. Review the design decisions and agree on the sketch, metrics and thresholds.
2. Use the branch for your part. After cloning, run `git fetch origin` and `git switch senses` for the existing collector branch. The other branches are face, brain and guard-dog. Merge current main into your branch before testing. Stage only the files you edited and inspect `git diff --cached`.
3. Open a pull request into main. Another member tests it and reviews the diff. Address comments before merging. Pull the reviewed changes into your working branch. Use the actual work dates, commit authors and review links.
4. Meet the requirement of 15 or more meaningful commits spanning at least three weeks. A possible schedule follows. Commit each real improvement when ready. Do not backdate work or split unchanged code to manufacture history.

| Week | Examples of reviewable outcomes |
|---|---|
| 1 | Design and sketch, data contract, CPU deltas, memory and disk, first idle and CPU diary |
| 2 | Seven member-drawn faces, alert transitions, sensor fallback, local startup and shutdown, one-hour report, file integrity |
| 3 | TCP change detection, forecast windows, stress comparison, bug fixes, integration checks, discussion rehearsal |

Stages 1–6 are registration and repository, first logs and stress run, dashboard and services, forecast and guard with experiments, clean deployment and evidence, then discussion by week 14. Every member practices the other branches.
