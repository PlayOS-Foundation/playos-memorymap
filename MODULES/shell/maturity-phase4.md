# playos-shell — Phase 4 sprint write-ups (parked-item closure)

> **scope** closure of every parked verification, CI and follow-up item from Phases 1–3 ·
> **last-verified** 2027-01-02 · **source of truth** `playos-shell/` (P3-S5 tree `2b51adb`),
> `playos-memorymap/MODULES/shell/maturity-phase{1,2,3}.md` parked lists ·
> **cost** ~5.5k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan),
[`maturity-phase1.md`](maturity-phase1.md), [`maturity-phase2.md`](maturity-phase2.md) and
[`maturity-phase3.md`](maturity-phase3.md). Phase 4 exists only to burn down the **parked
items** from the first three phases; it adds no new design scope.

## Parked-item inventory (source)

- **Device/hardware validation:** P1-S1 on-Ally scan timing; P1-S2/P3-S4 real s2idle
  suspend/resume; P1-S4 Library/Time/profile switch; P1-S5 confirm/toast modals; P2-S1
  modal/bar before/after; P2-S2 Media/Network/Profile/Library sidebar/Store Sources; P2-S3
  reduce-motion Home/Media/Users/Splash; P2-S5 trusted event flow; P2-S6 topbar/settings
  modal; P3-S1 Installer disk list, Gallery albums/move/delete, Users add/rename, System/Power.
- **Session screenshots/smoke:** P1-S3 Settings/shader; P2-S4 debug-screen matrix; the session
  half of all device items above (they name "session/device").
- **Remote CI execution:** P1-S6 Actions run; P3-S2 `smoke` first run; P3-S3
  `license`/`smoke`; P3-S4 `smoke`; P3-S5 `verify`/`smoke`.
- **Interaction/input injection:** P3-S2 navigation via injected input (`uinput` unavailable,
  debug-screen selection used); flows needing buttons (Users add/rename, Gallery move/delete,
  confirm holds, Settings/Store actions, lifecycle launch/exit).
- **Localization follow-ups (P3-S5):** 31 allowlisted files with English literals, Appearance
  `language` row, real non-English locale tables.

## Phase 4 sprints

| Sprint | Placeholder title | Summary | Covers |
|---|---|---|---|
| P4-S1 | Extended session smoke coverage | Add stateful-preset/extra-screen captures (appearance, gallery, time, profile, media, store sub-screens, installer/recovery states, developer, account, trophies, leaderboard), reduce-motion captures by seeding isolated profile settings, and a scripted session game lifecycle/trusted-event run; record images/logs as evidence. | Session half of P1–P3 smoke items |
| P4-S2 | ROG Ally device validation lane | Deploy the current build to the Ally (bind/update), run devd suites (`smoke`, game, bench), capture screenshots/streams, measure on-Ally scan timing and confirm/toast/modal states; run real s2idle resume (wake is human-assisted). | P1-S1/S2, P3-S4 device; device half of P1–P3 smoke items |
| P4-S3 | Remote CI verification and green runs | Diagnose and fix GitHub Actions failures (`verify`/`werror`/`sanitize`/`smoke`/`license`), watch pushed commits to green, record run URLs/conclusions and close the CI parked items. | P1-S6, P3-S2..S5 remote CI |
| P4-S4 | Input injection and interactive navigation smoke | Pick an input-injection path for headless sessions (dev-only scripted input hook or uinput helper), then script navigation flows: Library→Game Detail→launch/exit, Settings toggles, confirm hold cancel/confirm, Gallery move/delete, Users add/rename, Store sources; run in session smoke/CI and optionally Ally via `dev_input`. | P3-S2 navigation, P2-S4 matrix, interaction flows |
| P4-S5 | Localization follow-up | Extract the remaining 31 allowlisted files through `shell_str()` (burn down `tools/check-strings.allowlist`), add the Appearance `language` row, add at least one non-English/partial locale table exercising fallback and glyph coverage, extend tests/docs. | P3-S5 parked items |

---

## P4-S1 — Extended session smoke coverage

**Goal:** cover the parked session-side UI states with the existing headless Weston harness,
without new product code.

**Autonomous:** yes — host headless session (`tools/session_harness.py` +
`tools/smoke-session.py`), no device or user input needed for debug presets.

**Work packages:**
- **P4-S1-T1 Extra debug captures.** Extend the capture table with stateful presets and
  canonical screens beyond the 10-screen matrix: `appearance` + settings tab aliases,
  `gallery`, `time`, `profile`, `media`, `store-detail`, `store-sources`/`store-downloads`
  (canonical `store_sources`/`store_downloads`), `installer_confirm`, `recovery_logs`/
  `recovery_confirm`, `trophies`, `leaderboard`, `account`, `developer`,
  `games_search`/`games_nomatch`, `detail`; validate PNG + `debug screen override` markers
  (same rules as the P3-S2 matrix, no golden hashes).
- **P4-S1-T2 Reduce-motion captures.** Seed the isolated session profile settings
  (`reduce_motion: true`, `waves_stars` as needed) before `playos session` starts and capture
  Home/Media/Users/Splash for comparison with the default run.
- **P4-S1-T3 Trusted event flow.** Stage a stub/session-profile game in the isolated session
  root and drive `playos session --launch --screenshot` (or a control-socket `LaunchGame` +
  `TerminateGame` script) to exercise launch/exit/GameStarted/GameExited logs end-to-end.
- **P4-S1-T4 Evidence/docs.** Record captures/log findings in the sprint close-out and keep
  `smoke-session.py` CI runtime bounded.

**Progress (2027-01-02, autonomous):** 25/25 extra debug captures passed headlessly with PNG
validation + `debug screen override` markers (`appearance`, `display`, `audio`, `power`,
`input`, `bluetooth`, `gallery`, `time`, `profile`, `media`, `store-detail`,
`store-downloads`, `installer_confirm`, `recovery_logs`, `recovery_confirm`, `trophies`,
`leaderboard`, `account`, `account_register`, `developer`, `games_search`, `games_nomatch`,
`detail`, `login`, `downloads`); reduce-motion captures (`home`, `users`, `media`) 3/3 with
seeded profile settings. Stub-game trusted-event flow (T3) still open.

**Acceptance criteria:**
- [ ] Extra debug captures pass PNG/log validation headlessly (distinct hashes, no crashes).
- [ ] Reduce-motion captures launch and pass; no-motion screenshots differ as expected.
- [ ] Scripted game launch/exit session shows `GameStarted`/`GameExited` and returns to
      `SHELL_FOREGROUND` (logs), with a screenshot captured.
- [ ] Existing 10-screen smoke and `ctest` counts unchanged; docs/AGENTS updated for any new
      driver flag.

---

## P4-S2 — ROG Ally device validation lane

**Goal:** close the device-only parked checks on the live ROG Ally (`192.168.0.115`, devd/MCP
reachable).

**Autonomous:** partly — devd `dev_test`/`dev_input`/`dev_screenshot`/`dev_perf` are scriptable
without user interaction once the current build is deployed; real s2idle suspend/resume needs
a human to wake the unit, and flashing/repartitioning always needs explicit authorization.

**Work packages:**
- **P4-S2-T1 Deploy current build.** Build the Ally shell/rootfs (or bind-mount the current
  shell + assets with matching libraylib) and restart the shell; verify `dev_status`/doctor.
- **P4-S2-T2 Suites and screenshots.** Run devd `smoke` + `shell-scenes` suites, capture
  `dev_screenshot`/`dev_stream` for Library, Time, profile switch, Media, Network, Profile,
  Store Sources, Settings/topbar modal, Gallery, Installer disk list, Users, System/Power;
  record FPS/CPU evidence and on-Ally scan timing (P1-S1).
- **P4-S2-T3 Confirm/toast and reduce-motion states.** Drive hold-confirm modals and toasts
  with `dev_input`; toggle reduce-motion and capture Home/Media/Users/Splash.
- **P4-S2-T4 Real suspend/resume.** Park or trigger s2idle; verify resume log/audio/evdev
  recovery and timers post-wake (human-assisted wake).
- **P4-S2-T5 Evidence.** Record device build SHA, suite results, screenshot list and any
  gotchas.

**Progress (2027-01-02, autonomous):**
- Rebuilt `playos-shell` for the Ally (`output/ally`, `playos-shell-rebuild`), cleaned stale
  full TTFs from the target assets, deployed via MCP `dev_deploy` (binary sha256
  `b80d6a0da7937d1e…`, new pid, bind mounts 2/2). Shell log confirms `291 glyphs` fonts loaded
  on device and `entering main loop`; `dev_doctor` all checks OK.
- Terminated the leftover foreground sample game (`com.playos.sample-jungle-cave`, which was
  blocking screenshots); `dev_screenshot` then succeeded (1920×1080, 254,540 B, sha256
  `01270de9…`).
- `dev_test suite=smoke` passed (user-picker screenshot + bench: 22.79 fps avg, p50 16 ms,
  p95 20 ms, CPU 6.99%, 114 frames/5 s); `dev_perf` captured shell RSS 49.9 MB, compositor
  40.7 MB, overlay 47.9 MB, GPU 42 °C / 800 MHz / 13% busy.
- Remaining: per-screen parked device screenshots/streams, confirm/toast/reduce-motion via
  `dev_input`, on-Ally scan timing, real s2idle resume (human wake).

**Acceptance criteria:**
- [x] Current shell build runs on the Ally; devd doctor/smoke suite green.
- [ ] Screenshot/stream evidence for every parked device screen/state.
- [ ] Confirm/toast/reduce-motion states exercised via `dev_input`.
- [ ] Real suspend/resume verified (or explicitly parked with the human-wake reason).

---

## P4-S3 — Remote CI verification and green runs

**Goal:** make the GitHub Actions checks actually run green and close the CI parked items.

**Autonomous:** yes — `gh` is authenticated on this host; workflows trigger on push.

**Work packages:**
- **P4-S3-T1 Fix verify/werror/sanitize.** Add the `playos-init` checkout so
  `_deps/playos-init/ipc/ipc_framing.c` exists for `playos-platform-api` and
  `playos-runtime` (both resolve it through `_deps/playos-refdistro/src/playos-init`).
- **P4-S3-T2 Fix smoke job deps.** Install `glslang-tools` (wlroots vulkan renderer requires
  `glslangValidator`) and bump the host-deps cache key (`v2-`) so a partial cache from the
  failed run is not restored.
- **P4-S3-T3 Watch and fix follow-ups.** Watch the triggered `Shell verify` and
  `license-check` runs to completion; fix any subsequent failures (build, tests, smoke,
  soak) and re-push.
- **P4-S3-T4 Close out.** Record run URLs, commit SHAs and conclusions; mark P1-S6,
  P3-S2..P3-S5 remote-CI parked items closed once green.

**Acceptance criteria:**
- [x] `Shell verify` jobs (`verify`, `werror`, `sanitize`, `smoke`) green on the fix commit.
- [x] `license-check` green (already passing; remains green after font/header changes).
- [x] Run URLs and commit SHAs recorded in the sprint close-out.

**Implementation (2027-01-02):** root causes from the failing runs (`53279307915`,
`53278455014`, `53274980543`, `53273285148`): (1) CI checkouts lacked `playos-init`, and the
`playos-refdistro/src/playos-*` component symlinks are workspace-only (not tracked), so
platform-api/runtime could not find `ipc_framing.c`/`ipc_server.c`; (2) the smoke job's apt
list omitted `glslang-tools` (wlroots vulkan renderer probes `glslangValidator`); (3) the
failed first smoke run's partial deps cache needed a fresh key. Fixes: checkout `playos-init`
in verify/werror/sanitize, use `_deps/playos-init/ipc` for runtime (and prefer sibling
`playos-init/ipc` in `build-host-session.sh`, refdistro `a96b0af`), install `glslang-tools`,
bump cache key to `playos-host-deps-v2-<versions.lock hash>`. Commits: `d8d611b`, `d5f58d4`
(plus refdistro `a96b0af`). **All green:** `Shell verify` run
[53280260090](https://github.com/PlayOS-Foundation/playos-shell/actions/runs/53280260090)
success on `d5f58d4` — verify, werror, sanitize, smoke (10-screen smoke + resume-sim + 120 s
soak) all green; `license-check` run
[53280259972](https://github.com/PlayOS-Foundation/playos-shell/actions/runs/53280259972)
success. Closed parked items: P1-S6 (Actions run) and the remote-CI items of P3-S2, P3-S3,
P3-S4 and P3-S5.

---

## P4-S4 — Input injection and interactive navigation smoke

**Goal:** make button/interaction smoke testable without a physical controller, then cover the
flows that debug-screen selection cannot reach.

**Autonomous:** mostly — design, implementation and headless testing are autonomous; validating
the virtual pad on the Ally may need devd/root permissions (`dev_input` already exists).

**Work packages:**
- **P4-S4-T1 Input path decision.** Evaluate a dev-only scripted input source in the shell or
  `playos-session` (e.g. `PLAYOS_DEBUG_INPUT_SCRIPT=<file>` translating timed button events
  into `shell_input_poll()` state) versus a `uinput` virtual-pad helper; keep it gated to
  session/dev builds. Prefer the in-process hook for headless CI (no `/dev/uinput`).
- **P4-S4-T2 Scripted flows.** Cover Library→Game Detail→launch/exit (stub game), Settings
  toggles/text-size, hold-confirm cancel/confirm, Gallery move/delete, Users add/rename, Store
  sources add/remove, search/OSK open — assert screen transitions via logs and screenshots.
- **P4-S4-T3 CI integration.** Add a bounded scripted-input smoke run to the `smoke` job (or a
  second job) with artifact upload; keep the existing debug-screen matrix.
- **P4-S4-T4 Device check.** Use `dev_input` on the Ally where the in-process hook cannot
  apply; document any true device-only gaps (real controller hotplug/uinput).

**Acceptance criteria:**
- [ ] Dev-only input injection works in a headless session capture (no uinput required).
- [ ] Scripted flows trigger the expected screen/state logs and screenshots.
- [ ] CI covers at least one navigation + confirm-hold flow; docs updated.
- [ ] Device `dev_input` limitation recorded (or verified on Ally).

---

## P4-S5 — Localization follow-up

**Goal:** finish the P3-S5 localization tail: remaining literals, language UI, locale tables.

**Autonomous:** yes for code, tests and headless captures; translation wording QA benefits
from a human pass.

**Work packages:**
- **P4-S5-T1 Allowlist burn-down.** Extract the remaining 31 files in
  `tools/check-strings.allowlist` through `shell_str()` in batches (Users, Settings, Network,
  Account, Account Register, Profile, Media, Gallery, Game Detail, Installer, Recovery,
  Store detail/sources/downloads, System view, Time, Trophies, Leaderboard, Developer, Splash,
  `shell_bar`/`shell_hud`/`xmb_ui`/`ui_chrome`/`store_ui`/`downloads_ui`/`shell_probes`/
  `store_runtime`/`main`); shrink the allowlist and extend `SHELL_STRINGS`.
- **P4-S5-T2 Language UI row.** Add the `language` row to Settings → Appearance next to Font
  and Text size (validated ids, English default, fallback on unknown); update
  `test_settings`/`shell_fonts`-style validation.
- **P4-S5-T3 Locale tables.** Add at least one partial and one full non-English locale table
  (or a generated pseudo-language table) with English fallback per missing id, exercising
  the extended Latin glyph set; keep `%` format placeholders safe.
- **P4-S5-T4 Tests/docs.** Extend `strings` suite (partial locale fallback, new ids),
  `check-strings.sh` stays green with an empty/short allowlist; update AGENTS/README.

**Acceptance criteria:**
- [ ] `tools/check-strings.allowlist` empty (or reduced to a short documented set) and
      `check-strings.sh` green.
- [ ] Appearance exposes the `language` selector; English remains the default and unchanged.
- [ ] A non-English locale renders sample screens (pseudo/session captures) with English
      fallback for missing ids; `ctest` stays green with new assertions.
