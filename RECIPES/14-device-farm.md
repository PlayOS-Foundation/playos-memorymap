# 14 — Run the device farm (Sprint 45)

> **trigger** "run the suite on all devices", "which devices are registered", "device is
> busy", "test --all", "nightly device test" ·
> **last-verified** 2026-12-06 (Ally + host tests + a green self-hosted CI run) ·
> **danger** low; suites can launch games and take screenshots

**Preconditions** — a **dev** image (devd present), SSH reachable, host Python 3, and the
`playos-tools/tools/playos-dev` directory. The registry lives in
`~/.config/playos-dev/targets.json`; locks in `~/.config/playos-dev/locks/`.

**Steps**

```sh
cd /home/nikmes/playos/playos-tools/tools/playos-dev

# discover beacons and merge them into the registry
python3 playos_dev.py targets --refresh
python3 playos_dev.py targets

# add a device that does not broadcast (or override its SSH port/user)
python3 playos_dev.py targets add --host 192.168.0.115 --label lab --ssh-port 22
python3 playos_dev.py targets set <id> --cap hdmi=1 --label hdmi

# run one suite on one device / several / every registered target
python3 playos_dev.py --host 192.168.0.115 test --suite smoke
python3 playos_dev.py test --suite smoke --target <id>
python3 playos_dev.py test --all --suite smoke --jobs 2 --report /tmp/report.json
python3 playos_dev.py --host <id> test --suite bench-smoke --baseline baselines/ally-1080p.json
python3 playos_dev.py --host <id> test --suite bench-smoke --update-baseline baselines/ally-1080p.json --baseline-target-class ally-1080p

# a second run on the same device fails fast, or waits for the holder
python3 playos_dev.py test --all --suite smoke --wait-lock 60
```

- The beacon carries a stable `id` (`/data/config/device-id` on the device) and
  `caps` (`input`, `drm`, `audio`, `network`); labels are user data and survive refreshes.
  An explicit `--host` entry on an already-discovered host adopts the beacon id.
- A suite holds `flock` for the **whole** target run; `device_busy` includes the holder's
  pid/run. The kernel releases it if the process dies — there is no stale-lock timeout.
  Cross-host concurrency is not protected; CI uses a `concurrency` group.
- Suites resolve as `smoke`, `smoke.json`, `./suites/smoke.json` or a path. Steps accept
  `timeout_ms`, `retries`, `requires` (caps or labels; missing → `skipped` with
  `missing_cap:<x>`) and `optional` (failure recorded, target still passes).
- Reports: `output/tests/<run>/report.json` (aggregate) and
  `output/tests/<run>/targets/<id>/report.json`; screenshots under the target dir.
  Exit codes: `0` all pass/skip, `1` any failure/busy/error, `2` usage or no targets.
- Redaction strips token/secret keys; CI uploads only report + screenshots. Run
  `../../playos-refdistro/scripts/scan-artifacts.sh output/tests` before publishing.

**CI** — `.github/workflows/device-test.yml` in `playos-refdistro` runs on a self-hosted
runner labelled `playos-ally`, manual or nightly (`17 3 * * *`), against the repository
variable `PLAYOS_ALLY_HOST`, and uploads the sanitized artifacts. The runner needs Python 3,
`ssh`, and a key authorized on the dev image. `.github/workflows/device-bench.yml` runs on
the same runner and shares the `playos-device-ally` concurrency group (nightly `bench-smoke`
`43 4 * * *`, weekly `bench-full` `13 5 * * 0`, manual dispatch); see recipe 19.

**Success signal** — `targets` lists the device with its real id and caps; `test` exits `0`
with `"status":"passed"` in the aggregate; a concurrent run returns `busy` with a holder and
`--wait-lock` then acquires and passes.

**Known failures**

- `device_busy` — another suite (or a crashed shell script) holds the lock; wait or find
  the pid in the metadata.
- `no targets registered` — run `targets --refresh` or `targets add`.
- `no such target` — the id/host is not in the registry; `targets` shows the exact keys.
- `suite not found` — the name is not in `./suites` or the tool's `suites/`; pass a path.
- `missing_cap:<x>` — expected skip; add the label (`targets set <id> --label x`) only if
  the device really supports it.
- `device did not come back` after a reboot — the device is on a different DHCP address;
  refresh the registry.

**Evidence** — record the run id, target ids, per-target status and any skipped reasons;
paste the aggregate `report.json` path into the sprint/STATUS.
