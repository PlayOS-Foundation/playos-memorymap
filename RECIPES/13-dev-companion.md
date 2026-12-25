# 13 — Use the dev companion (playos-devd)

> **trigger** "hot-swap the shell", "playos-dev", "why is devd not running?", "deploy over SSH",
> "update the rootfs without USB", "resume a dropped upload", "crash triage", "frame times",
> "stream the screen" ·
> **last-verified** 2026-12-25 (S63/S73 + S89 device-profile diagnostics) ·
> **danger** none; flashing is a different recipe

**Preconditions** — a **dev** image (production has no `playos-devd`), SSH reachable (USB-C
Ethernet is the reliable path), and the host has Python 3. `playos-dev` lives in
`playos-tools/tools/playos-dev/`.

**Steps**

```sh
cd /home/nikmes/playos/playos-tools/tools/playos-dev

# health, token and tunnel are automatic
python3 playos_dev.py --host <ally> doctor
python3 playos_dev.py --host <ally> status
python3 playos_dev.py --host <ally> device-profile   # read-only profile id/hash + capability/mismatch report

# push a target shell + assets and hot-swap (verified SHA, lazy mounts, restart)
python3 playos_dev.py --host <ally> deploy \
  ../../../playos-refdistro/output/ally/target/usr/bin/playos-shell \
  --assets ../../../playos-refdistro/output/ally/target/usr/share/playos-shell/assets

python3 playos_dev.py --host <ally> shot --out /tmp/ally.png
python3 playos_dev.py --host <ally> logs shell -f
python3 playos_dev.py --host <ally> bench 6
python3 playos_dev.py --host <ally> rollback
```

**Profiling, tune/monitor and baselines (S63)**

```sh
python3 playos_dev.py --host <ally> bench 6 --target shell   # shell|compositor|overlay|game[:id]
python3 playos_dev.py --host <ally> perf                     # games, GPU mclk/VRAM, thermal, power, audio
python3 playos_dev.py --host <ally> logs game:com.playos.sample-bunnymark -f
python3 playos_dev.py --host <ally> tune --target game --seconds 10 --out report.json --csv report.csv
python3 playos_dev.py --host <ally> profile --seconds 5 --target shell --out shell.json
python3 playos_dev.py --host <ally> monitor --interval 1    # live host-side view; Ctrl-C exits

# benchmark suites + baseline compare (host-side compare works on saved reports too)
python3 playos_dev.py --host <ally> test --suite bench-smoke --baseline baselines/ally-1080p.json
python3 playos_dev.py --host <ally> test --suite bench-full --baseline baselines/ally-1080p.json
python3 playos_dev.py --host <ally> test --suite bench-full \
  --update-baseline baselines/ally-1080p.json --baseline-target-class ally-1080p
python3 playos_dev.py compare --run report.json --baseline baselines/ally-1080p.json

# S73 per-scene shell profiling (virtual pad; ~70 s)
python3 playos_dev.py --host <ally> test --suite shell-scenes \
  --update-baseline baselines/ally-1080p-shell-scenes.json
python3 playos_dev.py --host <ally> monitor --interval 1   # prints scene=<name> when present
```

- `device-profile` (S89) is read-only: it reports the installed `/usr/share/playos/device-profile.json`
  id/name/schema/sha256, display defaults, every capability's `supported`/`probed`/`effective`
  state and mismatches (`probe_without_profile` / `profile_without_probe`). `doctor` includes a
  `device_profile` check that fails on the generic fallback. Profile data is never mutated;
  inspect the image artifact per Sprint 87.
- `bench` reads S62 `PERF` records (or legacy lines) and returns `null` for unavailable fields;
  `source` says `metrics` or `legacy`. `target:"compositor"` is the compositor's view of role
  `shell`; `overlay` is the compositor's overlay record; `game` is the running game (app log
  preferred, compositor fallback).
- `profile` blocks devd for its duration (1–300 s); `tune` wraps it with a summary print and
  optional downloads. Reports JSON+CSV live in `/data/devd/reports/` (newest 20 retained) and
  include context: image build-info, profile, performance profile, power, sensors before/after.
- `shell-scenes` (`suites/shell-scenes.json`) profiles login/home/library/settings through the
  virtual pad, waits ≥6.5 s per scene so a fresh ≥5 s `PERF` window attributes the scene, and
  fails with `missing_scene:<name>` if a profile report lacks the expected `summary.scenes`
  key; `baselines/ally-1080p-shell-scenes.json` carries the 2026-12-19 idle scene evidence
  (1 fps per scene after the busy-hook fix) and optional per-workload `scenes` summaries.
  Remember `input destroy` leaves the shell's virtual-pad fd hung up; restart the shell
  (the suite ends with `restart_shell`) and never run concurrent input during a profile.
- `bench-smoke` (in `suites/`) captures `shell-idle` and `bunnymark` profiles; `bench-full`
  adds `shell-interaction` plus `bullet-hell`/`cel-shading`/`gl-wsi-demo`/`vulkan-wsi-demo`
  (see recipe 19 and `playos-tools/docs/benchmarking.md`). `--baseline` fails on FPS/low
  regression >10% (default) or p95/p99 increase >10% or GPU temp +5 °C; missing metrics are
  reported `skipped:missing_metric`; `--update-baseline` is explicit, requires one target and
  needs `--baseline-target-class ally-1080p` to retain the target class.
  `baselines/ally-1080p.json` carries the full `bench-full` workload set and the
  `shell-idle`/`bunnymark` keys used by `bench-smoke`; refresh it after material image/driver
  changes.

**Rootfs over the network (S31, dev images)**

```sh
# build a bundle from the current ally rootfs, deliver it, reboot into it
python3 playos_dev.py --host <ally> update --from-squashfs \
  --version dev-$(date -u +%Y%m%d-%H%M) --reboot

# or deliver an existing bundle
python3 playos_dev.py --host <ally> update \
  ../../../playos-refdistro/output/images/playos-0.3.0.playosb
```

- Scope is the **rootfs only**. Kernel, `BOOTX64.EFI`, initramfs and partition changes still
  need the USB installer.
- Success is `accepted:true` with the active slot flipped and `health:"pending"`; the next
  boot marks it good and the 3-strike rollback protects a bad image.
- `apply_failed` leaves the active slot untouched; the reason is the last
  `ApplyUpdate failed` line in `/data/log/init.log`.
- devd is single-threaded while init applies; don't run `status`/`doctor` concurrently.
- `--from-squashfs` uses the **new** version (`--version`), never the device's current build.

**Observability: crashes, perf, stream, resumable push (S44)**

```sh
python3 playos_dev.py --host <ally> crashes            # dmesg tail + service log context
python3 playos_dev.py --host <ally> perf               # fps percentiles, CPU/RSS, GPU
python3 playos_dev.py --host <ally> stream --seconds 10 --fps 1 --out /tmp/frames
python3 playos_dev.py --host <ally> push FILE --dest /data/x --raw
python3 playos_dev.py --host <ally> push FILE --dest /data/x --raw --resume-id <id>
```

- `crashes` reads `/dev/kmsg` and the newest `Assertion`/`segfault`/`signal=` marker, then
  quotes the surrounding lines from the owning service log. `/data/cores` is reported when
  present, but **coredumps are not produced** (`core_pattern=core`, no `RLIMIT_CORE`), so
  treat dmesg + log context as the real evidence.
- `perf` reads the latest shell `PERF` record (legacy fallback) plus 250 ms CPU/RSS per
  service/game, GPU/VRAM/clock/temp, thermal zones, power/profile and ALSA state/xruns and GPU sysfs (`gpu_busy_percent`, `pp_dpm_sclk`, `hwmon*/temp1_input`). An empty
  fps block means the shell is still starting.
- `stream` is opt-in, 1–2 fps, ≤60 s, base64 PNG events; frames are **dropped, not
  buffered**, if the link is slow, and `logs_stop` ends it early. It shares the log
  subscription, so `--seconds` bounds the capture.
- `push --raw` sends `u32 len | u64 offset | bytes` frames after a raw `push_begin`; a
  zero-length frame finalises and any error closes the connection.
- A dropped raw upload **detaches** its staging file. Re-send `--raw --resume-id <id>` (the
  id comes from the original `push_begin` result) to reopen, rehash the prefix and continue
  from `received`. Resume only works while the same devd process lives; a new upload
  without `resume_id` removes the stale partial.

**Boot-chain (v2) updates (S46)**

```sh
# rootfs + installed kernel; the CLI picks images/bzImage.install automatically
python3 playos_dev.py --host <ally> update --from-squashfs --version dev-... --reboot

# force a v1 rootfs-only bundle (only valid before the manager is installed)
python3 playos_dev.py --host <ally> update --from-squashfs --no-boot
```

- A v2 bundle carries `rootfs` + `boot`; init writes the boot payload to the inactive slot,
  resets attempts, flips the selector last, and reboots.
- **Legacy installs migrate in two steps:** apply one final v1 rootfs-only bundle, reboot,
  then a v2 bundle. The v2 path installs the manager and adopts the running kernel as the
  fallback slot.
- Once `playos/manager` exists, v1 is rejected with `boot_ab_requires_v2`; use v2 for every
  later update. `status` reports `boot_slots:true` / `update_boot:2`.
- If the new boot payload never starts, the manager falls back to the previous slot and init
  marks the failed slot `bad`; the device returns online without USB.

**Input injection and suites (S43, dev images with UINPUT)**

```sh
python3 playos_dev.py --host <ally> input attach          # create virtual pad/keyboard
python3 playos_dev.py --host <ally> restart shell         # shell picks it by name
python3 playos_dev.py --host <ally> input button SOUTH --hold-ms 90
python3 playos_dev.py --host <ally> input axis LEFT_X -20000
python3 playos_dev.py --host <ally> input destroy
python3 playos_dev.py --host <ally> test --suite suites/display.json
```

- `input attach` must precede `restart shell`; the shell prefers the exact name
  `PlayOS Virtual Gamepad` over the real pad.
- `suites/` ships `display`, `game`, `smoke`, `bench-smoke` and `shell-scenes`; reports/artifacts go to
  `output/tests/<timestamp>/<host>/`.
- The first image with UINPUT needs USB; afterwards rootfs updates cover shell/devd.
- Media Bar axes: left/right changes the category, up/down moves the item (the display
  suite navigates Settings with right, then down to the HDMI row).

**Deploy all, discover and visual checks (S42)**

```sh
cd /home/nikmes/playos/playos-tools/tools/playos-dev
python3 playos_dev.py discover                 # hear the UDP beacon, cache targets
python3 playos_dev.py --host last deploy --all # compositor -> shell -> overlay
python3 playos_dev.py --host last shot --burst 3 --interval 300 --out /tmp/run
python3 playos_dev.py --host last shot --region 100,100,320,180 --out /tmp/crop.png
python3 playos_dev.py --host last shot --baseline home --tolerance 16 --diff \
  --out /tmp/home.png
python3 playos_dev.py --host last rollback --service compositor
```

- `deploy --all` verifies each ELF's `PT_INTERP` is musl and swaps in the order above;
  a compositor swap restarts shell and overlay for you.
- The beacon is UDP 7789 every 2 s and carries no secrets; `--host last` uses the cache.
- Exact baselines are noisy on animated UI; use `--tolerance`/`--region`. PNG read is
  pure Python (~4 s for 1920×1080); `--diff` writes `<out>.diff.png`.

**Device control without the UI (S41)**

```sh
python3 playos_dev.py --host <ally> display                 # connectors + HDMI policy
python3 playos_dev.py --host <ally> display external        # write policy live
python3 playos_dev.py --host <ally> config                  # validated settings
python3 playos_dev.py --host <ally> config set theme dark   # restart_required
python3 playos_dev.py --host <ally> config set hdmi_mode mirror  # live
python3 playos_dev.py --host <ally> games                   # id/name/version/running
python3 playos_dev.py --host <ally> games launch com.playos.sample-bullet-hell
python3 playos_dev.py --host <ally> games terminate
python3 playos_dev.py --host <ally> slots                   # active/version/health
python3 playos_dev.py --host <ally> logs shell --grep playtime --level info --since-boot
```

- `config set` targets the **active profile's** store (`/data/profiles/<id>/settings/settings.json`)
  for theme/accent/status_bar/screenshot/reduce_motion/ui_sounds; `hdmi_mode` remains in the
  system store (`/data/config/settings.json`, also `time_zone`, `brightness`, `volume`). Everything except `hdmi_mode` needs
  `restart shell` to apply (the shell owns and may flush the store).
- `status` reports the active `profile {id,name,color,guest}` and `doctor` includes a
  `profile` check; `shot`/`stream` find the newest screenshot across
  `/data/profiles/*/screenshots` (plus legacy `/data/screenshots`).
- The shell boots to the **user picker** on S21 images; `restart shell` lands there too.
  Sign in with `SOUTH` on the virtual pad (attach before restart), or use a debug screen.
- `display` omits `enabled`/`scale` (not exposed by sysfs); policy + connector status is
  the truth.
- `slots rollback` reboots and flips the slot — treat as destructive.
- `games terminate` with no game returns `not_running`.

**Clock and Wi-Fi without SSH (S47/S48)**

```sh
python3 playos_dev.py --host <ally> time status
python3 playos_dev.py --host <ally> time sync      # arms a round, polls ≤12 s
python3 playos_dev.py --host <ally> time set 1796512345
python3 playos_dev.py --host <ally> wifi status   # state/ssid/ip/signal_dbm
python3 playos_dev.py --host <ally> wifi saved    # stored SSIDs, never the PSK
python3 playos_dev.py --host <ally> wifi forget HomeNet
```

- `time` ops relay init's `TimeStatus`/`SyncClock`/`SetClock`; devd does not own the clock.
  `time sync` returns as soon as the round is armed (`pending:true`) and the CLI polls until it
  clears or 12 s elapse. `source` is `none|firmware|floor|manual|ntp`.
- `wifi status` relays `NetworkStatus` to `playos-net`; `saved` reads the profile files directly
  without exposing keys; `forget` relays `ForgetNetwork` and reports `forgot:false` on a
  `ForgetNetworkError`.
- See recipe 15 for the clock contract and `playos-spec/src/runtime-ipc.md` for the Wi-Fi
  messages.

If the device was reflashed and its SSH host key changed, pass the known-hosts file you use for
that device:

```sh
python3 playos_dev.py --host <ally> --ssh-known-hosts ~/.ssh/known_hosts doctor
```

**Success signal** — `doctor` shows the expected shell hash and bind mounts; `deploy` returns old
and new PIDs with `restarted:true`; `status` shows the new hash/PID; `shot` returns a new PNG whose
dimensions are 1920×1080; `bench` returns a non-zero FPS.

**Known failures**

- `ssh ... exit 255` / `unauthorized` — devd not running, wrong token, or a changed host key.
- `not_found` for hot-swap — push the binary/assets first; staging paths are relative to
  `/data/devd/`.
- `denied` on assets — the tar is not strict ustar, or contains a symlink/hardlink/device/`..`.
- `bench: no metrics in bench window` — wait for a 5 s `PERF` window (S62 image) or check that the target log exists; legacy images still produce the available fields and `null` for others.
- `perf` shows an empty fps block for the same reason; CPU/RSS/GPU still populate.
- `stream` returns no frames — it is opt-in per call and shares the log subscription;
  check `logs shell` first and keep `--seconds` short on slow links.
- `push --raw` fails `resume` — the devd process changed, or the id is from another upload;
  start a fresh push (the stale partial is removed).
- **TCP accepts but no hello response** — devd is blocked on fd 0 (`/dev/console`) from a
  zero-initialized client slot; see G-038. The fixed binary initializes slots to -1.
- Production image — devd is intentionally absent; use a dev image.

**Evidence** — record the old/new PID, binary SHA, screenshot path/hash and the deploy result.
The device log is `/data/log/devd.log`; the service stderr is `/data/log/devd-stderr.log`.
