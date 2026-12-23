# 19 — Run benchmark workloads and regression compare

> **trigger** "run the benchmark", "bench-full", "bench-smoke", "update the baseline", "did performance regress?", "device-bench workflow" ·
> **last-verified** 2026-12-23 (Sprint 64) ·
> **danger** low; the suite launches games, uses the virtual pad and restarts the shell on the dev device

**Preconditions** — a **dev** image (devd present; production has none), the Ally or another
dev target reachable via `playos-dev`, Python 3 on the host, and the workloads seeded under
`/data/games/`. For `shell-interaction` the target must have the `input` cap (UINPUT); the
suite signs in through the user picker and restores the shell, but do not drive the same
device manually during a run. Read `playos-tools/docs/benchmarking.md` for workload and
tolerance details.

**Steps**

```sh
cd /home/nikmes/playos/playos-tools/tools/playos-dev

# health first (the workflow does the same)
python3 playos_dev.py --host <ally> doctor

# fast smoke (shell-idle + bunnymark) and the full workload set
python3 playos_dev.py --host <ally> test --suite bench-smoke \
  --baseline baselines/ally-1080p.json
python3 playos_dev.py --host <ally> test --suite bench-full \
  --baseline baselines/ally-1080p.json

# host-only comparison of a saved report
python3 playos_dev.py compare --run output/tests/<run>/report.json \
  --baseline baselines/ally-1080p.json

# refresh the checked-in baseline (single target only; keep target_class ally-1080p)
python3 playos_dev.py --host <ally> test --suite bench-full \
  --update-baseline baselines/ally-1080p.json \
  --baseline-target-class ally-1080p

# CI: manual run (schedule runs bench-smoke nightly and bench-full weekly)
gh workflow run device-bench.yml -f suite=bench-full
gh run list --workflow device-bench.yml --limit 5
```

- Suite artifacts: `output/tests/<run>/report.json` (aggregate),
  `output/tests/<run>/targets/<id>/report.json`, and `reports/*.json|*.csv` under the target
  dir. Compare rules: fps lows down >10% or p95/p99 up >10% fail; GPU temp +5 °C fails;
  missing metrics are `skipped:missing_metric`. `bench-full` keeps `shell-idle`/`bunnymark`
  keys so `bench-smoke` compares against the same baseline; `ally-1080p-shell-scenes.json` is
  separate (Sprint 73).
- `profile` blocks devd, so `shell-interaction` profiles the settled shell after the scripted
  navigation; it is not an input-during-profile latency test.
- Re-record the baseline after material image/driver changes (including the Sprint 84
  Buildroot/Mesa refresh) and note the image build-info in the commit message.

**Success signal** — `report.json` has `"ok": true`, `benchmarks[]` contains the expected
labels with `baseline.status: "passed"` (or a documented optional/missing-cap skip), and the
CI workflow uploads `device-bench-<suite>` artifacts. A scheduled preflight failure records
`device_unavailable` in the step summary and `output/device-unavailable.json` without a red
run; a manual dispatch fails instead.

**Known failures**

- `missing_cap:input` — the target has no virtual gamepad (UINPUT); `shell-interaction` is
  skipped, but allocate the S43/UINPUT capability to run the full suite.
- `missing_workload` / `skipped:missing_metric` — baseline lacks that label/metric; update the
  baseline explicitly from a full single-target run; do not hand-edit numbers.
- `threshold_failed:min_fps` — a workload produced no/too few frames (game did not launch or
  render); check `logs game:<id>` / `crashes` before blaming performance.
- `device_busy` — `device-test.yml`, another suite, or a manual run holds the per-device
  flock; wait or use `--wait-lock`.
- `device_unavailable` — scheduled CI could not reach the Ally (preflight doctor); rerun when
  the device is online. Manual runs show the doctor output and fail.
- baseline compare runs in the wrong dir — pass `baselines/ally-1080p.json` relative to
  `playos-tools/tools/playos-dev` or an absolute path.

**Evidence** — record the suite/run id, target id/caps, `report.json` path, baseline path +
tolerances, image build-info (`version`/`spec`/`shell`), performance profile, and the CI run
attempt (green or `device_unavailable`). Refresh reason goes in the baseline commit message.
