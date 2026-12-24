# 09 — Resuming work

> **scope** how to pick the work back up: validation loop, residuals, follow-ups ·
> **last-verified** 2026-12-24 · **source of truth** sprint docs + `playos-refdistro/docs/evidence` ·
> **cost** ~1.2k tokens
>
> **The open list is not here.** What is unfinished lives in [`STATUS.md`](STATUS.md) §Parked and
> §Next. This file holds the *how*: the on-device loop, the residuals that are accepted rather
> than pending, and the traps already closed.

## The on-device validation loop

Build `make ally-dev-usb-image`, flash ([`RECIPES/04`](RECIPES/04-build-and-flash-ally.md)),
then check behaviour, not just boot:

- **Gestures (S14, verified on hardware):** tap **COMMAND** = screenshot (shell and in-game);
  tap **ARMOURY CRATE** = in-game menu. A tap/hold split on one button is impossible — the
  `hid-asus` driver reports both as momentary pulses. Settings row: "Screenshot on COMMAND".
- **Screenshots:** `screencopy` writes `/data/screenshots/playos-<epoch>.<ms>.png`. Honour the
  `wl_shm` format (`0x34324258` = XBGR8888 on the Ally) or red/blue swap. `playos-recovery`
  writes its own PNGs because the shell gesture is unavailable when the shell is the failure.
- **Overlay:** hidden overlay must ignore the gamepad; d-pad decoded from `ABS_HAT`; focus list
  (Resume / Quit / Profile), B resumes, Quit needs a held A; the first input poll after
  `about_to_show` is discarded (it used to replay gameplay backlog and dismiss the menu in 2 ms).
- **Idle behaviour:** the shell is damage-driven — idle it settles near 8 fps and ~2.6 % of a
  core. Only discrete input counts as activity: the right stick rests with a ±128 `ABS_RY`
  oscillation (~65 events/s), so raw evdev traffic can never be the activity signal.
  Diagnostic screens request full rate explicitly.
- **Read this first when instrumenting:**
  `playos-compositor: fps shell=N game=M (commits/s) present zero-copy=X copied=Y` — per-role
  frame rate and how frames reached the panel (100 % zero-copy measured on the Ally).

Then record evidence per [`RECIPES/05`](RECIPES/05-verify-on-ally.md). "Verified on device"
without a hash match and a quoted log line is not evidence.

## Residuals — accepted, not pending

1. **Boot time.** Installed path was 3.28 s to shell-ready at S13 and measured **3.139 s** on
   the S84 image (S83: 2.953 s), under the 5 s target; the live path is 5.63 s and device-bound
   (the dock's USB hub means the stick's partitions are unusable until ~4.6 s). The remaining
   lever is shipping a minimal initramfs kernel as the install payload — optional, not critical.
2. **F3 no-DRM case.** Recovery needs no GL, but a machine with *no* DRM device at all would
   still need a kernel-console text UI.
3. **Samples do not ack `BACKGROUND`** within 500 ms, so init `SIGSTOP`s them. Cosmetic.

## Open follow-ups (not sprint work)

- Installer `wipefs` on reinstall: symptom never re-tested since the installer began releasing
  the target's mounts itself (`playos_format_release_target`).
- Internal install runs the **old kernel**: the A/B payload is rootfs only, so an installed
  system keeps the kernel from the medium it was installed from.
- QEMU dev rig: `/data/log/compositor-stderr.log` once showed stale lines although
  `rootfs.cpio` had the new code. Dev tooling only, unresolved.
- Spec `testing.md` gaps: **P5** hostname identity (`uname -n` reports `(none)`), **P6** dev
  image missing `evtest`/`modetest`/`weston-info`, **P7** `playos-ctl` specified but not
  implemented (diagnostics mean reading `/data/log/*` and `/sys`).

## Closed — do not re-investigate

2026-09-12: `RollbackSlot` corrupting `boot.json`; the 4 s recovery watch on every boot; hidden
overlay consuming gamepad input; Ally d-pad not decoded; B not quitting in game; screencopy
`SIGABRT` + role leak + red/blue swap; overlay dismissing itself on first show.

2026-09-13: **F3** (SimplEDRM + compositor software path + GL-free `playos-recovery`, QEMU and
Ally); **P2/P3/P4** (in-game fps, 100 % direct scanout, damage-driven shell); **P1** first cuts
(7.66 → 6.49 → 3.28 s); **T10** install verified end-to-end (8/8 steps, seamless handoff,
failure returns to the shell).

2026-09-24: Sprint 16 Wi-Fi verified on hardware, including the `mt7921e` race (`init` sampled
`/sys/class/net` 0.36 s before the interface existed — fixed by retrying from the housekeeping
tick) and an uninitialised-SSID leak in `wpa_status()`.

2026-09-26: Sprint 22 spike — LVGL renders into a raylib texture with controller navigation and
no frame-cost regression (Path 1 confirmed).

## Signals the sandbox is active (log spelunking)

- `manifest signature verified: …` or `WARN: game manifest is UNSIGNED …` at spawn.
- No `WARN: Landlock unsupported` / `Landlock setup failed` / `seccomp filter failed`.
- The game runs; `/data/saves/<id>` is owned by uid 1001; `ps` shows `playos-game`.
