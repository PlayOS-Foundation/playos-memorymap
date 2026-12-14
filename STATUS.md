# STATUS

> **scope** the only current-state document in this map ·
> **last-verified** 2026-12-13 · **source of truth** `playos-spec/src/sprints/roadmap.md`, `playos-refdistro/versions.lock`, repo HEADs ·
> **cost** ~2.7k tokens
>
> States: `done` · `progress` · `spec` (specified, no code) · `parked` (code done, verification open).
> Evidence: `device` (ROG Ally) · `qemu` · `zenbook` · `host` (ctest) · `none`.

## Sprints

| Sprint | State | Evidence | Note |
|---|---|---|---|
| 0–12 | done | device (2: host/nested) | boot, init, compositor, shell, storage, launch, audio, power, installer, A/B, sandbox |
| 9.5 / 13 / 13.6 / 13.7 / 14.5 | parked | device | implemented; only device-verification closes remain (see §Parked) |
| 14 | done | device | production readiness, signed preview release |
| 15 | parked | host + emulator | SDK done; one check open — desktop windowed run |
| 16 | done | device | `playos-net` Wi-Fi, verified on the Ally 2026-09-24 |
| 17 | done | device | touch + OSK (input transport corrected by ADR-0013) |
| 18 | superseded | — | LVGL shell port T1–T10 retired by S28; T11/T12 cancelled (ADR-0014) |
| 19 | done | none | marketplace assessment only, by design |
| 20 | spec | — | media/browser strategy; not started |
| 21 | spec | — | local user profiles; foundation for S25 |
| 22 | parked | device | LVGL spike, go/no-go confirmed 2026-09-26; partial-upload rendering unexercised |
| **28** | **parked** | device screenshots | Media Bar core + Games — delivered; S29 completed the surface; controller routing/frame/touch parked |
| **29** | **parked** | device screenshots | Media Bar completion — four columns, five-tab Settings, theme, rail-less recovery/installer; input matrix/frame timings parked |
| 30 | done | device + qemu | Dev companion — protocol, CLI/MCP, init auto-spawn and production exclusion verified; Ally auto-spawn path parked |
| 31 | done | device | network A/B update via devd/CLI: slot flip/health, /data intact, tamper/oversize/name/game-running rejected; devd hot-swapped, image rebuild needed for persistence |
| 32 | parked | device screenshots | interaction & feedback: toast/thumbnail, focus helpers, reduce motion, UI sounds; tone feel/smoothness pending a human check |
| 33 | parked | device screenshots | information surfaces: status modes (1/0 migrated), About, playtime/last-played/size; a real playtime session parked |
| 34 | parked | device screenshots | robust flows: empty states, network line, live update reason, installer summary, recovery hold/log metadata; no-radio + destructive hold parked |
| 35 | parked | device screenshots | library groups, favorites, recent, filter/no-match, view tests; OSK typing/Y toggle/touch parked |
| 36 | parked | device screenshots | five palettes, accents, clean gradient background (waves/sparkles removed), rail 0.34, crisp typography, license, tests; perceptual checks parked |
| 37 | parked | host tests | versioned settings store, migration, backup; on-device migration parked (Ally offline) |
| 38 | parked | host tests | screenshot gallery: scan tests pass; device grid/viewer/delete/memory parked |
| 23 | in progress | host + QEMU guest + CI dry run | internet updates, split: **23.1 done**, **23.2 done** and green in CI (`47773925266`), **23.3 T1–T9 done** (libcurl + CA, `playos-update-fetch`, init preconditions/staging, runtime helpers, T8 QEMU host harness + rootfs assertion 19/19, T9 close-out; 9/9 init and 1/1 runtime host tests); **23.4 preflight done** (manifest URL policy, dev-channel assets, runtime event/apply-reason helpers, QEMU guest E2E **20/20** happy path + channel mismatch); **`dev-v0.3.1` published**: `dev-latest` carries the verified 0.3.1 manifest, signature and bundle; **23.4 T1–T3 done** (shell `b8ebc05`: pure reducer + update modal, `test_update_flow`, 6/6 host tests); **first device run found a fresh-install bug**: boot.json's manufactured `0.1.0` made 0.3.2 offer itself; fixed in init `30e5b68` (compare build-info + reconcile boot.json) and `dev-v0.3.3` tagged; **T4 shell-driven QEMU 26/26** (check/download/staged/screenshot, channel_mismatch, checksum_mismatch); **second device run**: 0.3.3 apply failed (rootfs had no `/EFI`, ESP never remounted, uninitialized boot.json wrote the running slot); Ally recovered to slot A, fixed by post-build `/EFI` + init `91e9752`, `dev-v0.3.4` tagged; T5 apply/rollback remains |
| 24–27 | spec | — | marketplace v1; S25 gated; website; S27 identity backbone reviewed ready |
| 39 | parked | device | local-only Galaga PSP port: musl+glibc builds, install, launch, 4× fill with a widened 480 px field and 20-column/80-enemy formation, uncapped per-press fire, smooth ship movement, bullet shimmer + exhaust trails + acceleration, 99 lives + dual start (1920×1088, 8 px overscan), 120 Hz render/60 Hz logic; controller/audio human check parked |
| 40 | done | device (user) | HDMI hotplug fix (per-output listeners/addons) + Mirror / Only External policy + Display row; runtime bind-mount/devd deploy, user-confirmed with 4K monitor |
| 41 | done | device | devd display/config/games/slots/log filters; rollback parked (destructive); devd hot-swapped, image rebuild for persistence |
| 42 | done | device | service hotswap/deploy --all, UDP discovery + cache, screenshot burst/region/baseline/diff; devd hot-swapped, image rebuild for persistence |
| 43 | done | device | virtual gamepad/keyboard + suite runner; display/game suites pass; one-time USB image for UINPUT |
| 44 | done | device | observability/transport: crash triage, perf percentiles, raw/resumable push, screen stream; shell+devd hot-swapped, image rebuild for persistence |
| 45 | done | device + CI | device farm: stable ids/caps, registry, flock (`device_busy`), `test --all`, aggregate report, scanner + self-hosted workflow; runner green, image rebuilt |
| 46 | done | device + qemu | boot-chain A/B: manager, installer layout, bundle v2, init selector/attempts, CLI `update --boot`; Ally verified update, tamper rejection, rollback and v1 rejection |
| 47 | done | host + live NTP + device | system time: SNTP in init, floor beats a wrong firmware clock, `/run/playos/time/status`; clean reboot proved `using floor … over firmware …` at 2.9 s; System/Power split verified. Parked: suspend wake test, Wi-Fi profile persistence (S16 defect) |
| 48 | done | host tests + device | Wi-Fi profiles: boot rejoin, silent reconnect, wrong key leaving the profile intact, and Forget→prompt all verified on the Ally; retry/re-arm, `saved` flag, `wifi` verbs. A network never joined is inherited, not separately tested |
| 49 | done | host tests + device | time zone selection: IANA zones + tzdata (+295 KB), zone list in Date & Time, local-time manual entry; Athens selected, correct on screen, survives reboot (owner-confirmed) |
| 50–52 | done | local-only | Galaga arcade polish, cabinet pass and Endless Assault; implemented/owner-observed 2026-12-08; not a release artifact |

Execution order is **not** numeric: the roadmap's "Implementation Order" lanes win
(A = shell modernization, complete through S40; B = identity S27→S25/S26; C = profiles/updates/store).

## Pins vs HEAD (drift = image does not contain local work)

| Component | Pin | HEAD | Drift |
|---|---|---|---|
| spec | `e0d7c54` | `3a480ac` | docs only — S50–S52 + shell Power-spec edits |
| init | `91e9752` | `91e9752` | — (S23.4 safe apply + build-info compare) |
| compositor | `c435868` | `c435868` | — |
| runtime | `baa1898` | `baa1898` | — (S23.4 optional URL + apply reason) |
| platform-api | `f0a2dc3` | `f0a2dc3` | — |
| shell | `b8ebc05` | `b8ebc05` | — (S23.4 flow + Power profile) |
| samples | `a9cbd87` | `a9cbd87` | — |
| raylib / buildroot | `dbc56a8` (6.0) / `d38b4915` | — | — |

Kernel `6.12.103`. `versions.lock` is the contract for fresh clones and CI; the workspace
builds the working tree because `src/playos-*` are symlinks to the sibling repos.
The Ally runs an older image; its shell is hot-swapped from `output/ally` (S49 + the S48
follow-up + the Power-profile UI fix), and `playos-devd`/compositor pieces remain runtime
bind-mounts. An image rebuild/flash is needed for persistence; the S45 dev image has not been
flashed.

## Parked checks (code done, proof missing)

1. **S32 tone feel and motion** — tone levels/click-free envelope, focus glow aesthetics, reduce-motion smoothness; needs a human ear/eye.
2. **S28/S29 input matrix on the Ally** — controller routing across four columns, Settings panels, theme switch, OSK connect, launch/return, touch, per-screen frame times and the 12 ms budget. Every panel was captured via the dev debug selector; input could not be injected (no `/dev/uinput`).
2. **S22 partial-upload rendering** — `LV_DISPLAY_RENDER_MODE_PARTIAL` + `glTexSubImage2D`; the spike's static screen flushed once.
3. **S15 desktop windowed run** — `sdk/scripts/build-desktop.sh playos-samples/sdk-reference`, run `build-desktop/bin/game`; repro in `Sprint-15.md`.
4. **S14.5 forced failure** — kill `playos-install-worker` mid-install; expect the error card, not a stalled bar.
5. **S14.5 standalone installer rerun** — `PLAYOS_INSTALL_TARGET=… playos-installer`.
6. **Live-path boot 5.63 s** vs the <5 s target — device-bound (dock USB hub); installed path is 3.28 s and meets it.
7. **T9 CI release run** — `release.yml` signing verified by hand; one green CI run remains.
8. **F3 no-DRM case** — recovery needs no GL, but a machine with no DRM device still needs a console text UI.
9. **Flash the S45 dev image** — `output/ally/images/playos-ally-dev-usb.img` carries S45
   (device id/caps, farm tooling, S44 shell/devd); the Ally still runs the pre-S45 image with
   a runtime bind-mount. A fresh install still needs Wi-Fi-first for LAN.
10. **S39 controller/audio/suspend** — the local Galaga port renders at 4× fill, runs ≥60 fps and exits cleanly under scripted play; physical D-pad/stick/A/B feel, audio output and the real overlay suspend/resume path need a human. Input cannot be injected (no `/dev/uinput`).

## Next up

1. **S23.4-T5 on the Ally** — the Ally is recovered on slot A (0.3.2); when `dev-latest` is
   0.3.4, Check → Download → Apply and verify the post-reboot check says up to date, then the
   tamper/rollback proofs.
2. **S21 local profiles** (small; gates S25), then **S27 → S25 → S26**.
3. **S24 marketplace** (needs S23 and the Store screen).

## Settled — do not re-investigate

- Shell's ~8 fps idle rate is the **idle policy**, not a defect; animated UI must mark itself busy.
- Samples do not ack `BACKGROUND`; init `SIGSTOP`s them. Known, cosmetic.
- The LVGL shell is retired (ADR-0014); `playos-lvgl` remains only for the overlay OSK.
- Image CI is manual-only (`qemu-build`, `intel-build`, `production-build`); releases are tag-driven (`v*`, `dev-v*`) — see `RECIPES/12`.
- `03-repositories.md`-era claims that Wi-Fi/installer/recovery are unbuilt are obsolete.
- 2026-09-12 / 09-13 fixes (RollbackSlot `boot.json`, 4 s recovery watch, hidden-overlay input,
  Ally d-pad, screencopy SIGABRT, overlay first-show dismiss, F3) are closed — details in `09-next-steps.md`.

## Open follow-ups (not sprint work)

- Installer `wipefs`-on-reinstall symptom never re-tested since the mount-release change.
- Internal install runs the **old** kernel: the A/B payload is rootfs only.
- QEMU guest `compositor-stderr.log` showed stale lines once; dev tooling only.
- Spec `testing.md` gaps: P5 hostname identity, P6 missing dev tools, P7 `playos-ctl` unimplemented.
- Shell Power-profile control is hot-swapped on the Ally but uncommitted and not in the image;
  rebuild/flash (or an update bundle) is needed for persistence. The same applies to the S48
  follow-up and the spec edits.
