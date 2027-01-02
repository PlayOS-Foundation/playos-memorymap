# playos-shell — Phase 4 sprint write-ups (parked-item closure)

> **scope** closure of every parked verification, CI and follow-up item from Phases 1–3 ·
> **last-verified** 2027-01-02 (P4-S1–P4-S4 implemented — P4-S2 device validation complete
> incl. real s2idle resume; P4-S4 scripted-input flows implemented and locally verified;
> P4-S5 implementation-ready) ·
> **source of truth** `playos-shell/` (P3-S5 tree `2b51adb`, P4-S1 `5001ebb`, P4-S4 `5e612e2`),
> `playos-memorymap/MODULES/shell/maturity-phase{1,2,3}.md` parked lists ·
> **cost** ~14k tokens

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
| P4-S5 | Localization follow-up and residual P4 closure | Extract the remaining 31 allowlisted files through `shell_str()` (burn down `tools/check-strings.allowlist`), add the Appearance `language` row, add at least one non-English/partial locale table exercising fallback and glyph coverage, extend tests/docs; fold in the residual P4 items: OSK text-entry flows (Users add/rename, Store source add, Library search) and the dev-v0.3.60 ARP-retry-after-resume device check. | P3-S5 parked items + P4-S4 deferred OSK flows + P4-S2 ARP-retry follow-up |

---

## P4-S1 — Extended session smoke coverage

**Goal:** cover the parked session-side UI states with the existing headless Weston harness,
without new product code.

**Covers:** session half of P1–P3 smoke items · **Status:** implemented 2027-01-02
(`playos-shell` `5001ebb`, `playos-init` `1bbab27`, pin `playos-refdistro` `24cf13d`).
**Autonomous:** yes — host
headless session (`tools/session_harness.py` + `tools/smoke-session.py`), no device or user
input needed for debug presets.

**Decisions locked:**
1. **Driver surface.** Keep the default 10-screen matrix/CLI unchanged. Add `--extended`
   (the 25 extra presets below), allow `--screens` to accept those names, `--reduce-motion`
   (seed `data/profile/...` → `data/profiles/default/settings/settings.json` with
   `{"v":1,"reduce_motion":true,"waves_stars":false}` before `playos session` starts; verified
   ad hoc 3/3), `--seed-settings FILE` (generic JSON seed for P4-S5 locale runs), `--game DIR`
   (lifecycle mode, below), `--terminate-after S` (seconds after `async: game started` before
   terminating), and repeatable `--expect-log TEXT` (assert in `shell.log`) /
   `--expect-compositor-log TEXT` (assert in `compositor.log`). Report records the options and
   capture list; park/exit-code rules stay.
2. **Extra capture list (25).** `appearance`, `display`, `audio`, `power`, `input`,
   `bluetooth`, `gallery`, `time`, `profile`, `media`, `store-detail`, `store-downloads`,
   `installer_confirm`, `recovery_logs`, `recovery_confirm`, `trophies`, `leaderboard`,
   `account`, `account_register`, `developer`, `games_search`, `games_nomatch`, `detail`,
   `login`, `downloads`. Each asserts PNG validation + `debug screen override: <name>` +
   `entering main loop` + `screenshot -> ... (ok=1)`.
3. **Reduce-motion (T2).** Add one log marker `boot splash skipped (reduce motion)` in
   `screen_splash_enter()` when `!shell_motion_enabled(s)`; run
   `--reduce-motion --screens splash,users,home,media` and assert the marker on `splash` plus
   successful captures (no golden hashes; animated frames vary run-to-run).
4. **Trusted event flow (T3 — `--game DIR` lifecycle mode).** Verified locally:
   `PLAYOS_SDK=<sdk root> playos build playos-samples/sdk-reference --profile session` builds
   `build-session/bin/game` in ~1 s (the session SDK root must contain both
   `scripts/build-session.sh` and `session/`; in CI build the payload directly into
   `_deps/playos-tools/sdk/session` and check out `playos-samples`). In `--game` mode the
   driver does **not** pass CLI `--screenshot` (it races game exit): it launches
   `playos session DIR --no-build --launch --no-overlay --size WxH`, polls `shell.log` for
   `async: game started` (≤30 s), waits `--terminate-after` (default 0.5 s), then sends a
   `TerminateGame` frame (`struct.pack("<II", 0x504C4F53, len)` + JSON `{"v":1,"type":
   "TerminateGame"}` on `SOCK_SEQPACKET <root>/run/control.sock`; verified handler in
   `playos-init/session/handlers.c:550`), polls for `async: game exited` (shell.log) and a
   `foreground ... -> SHELL_FOREGROUND` transition (compositor.log, logged by
   `state_machine.c:106`), locates the shell pid from the CLI's direct `/proc` children and
   sends `SIGUSR1`, waits for `screenshot -> ... (ok=1)`, copies/validates the PNG, then
   sends SIGTERM to the CLI and checks cleanup. Markers: `async: game started`/`exited`
   (shell.log), `GameSurfaceReady from compositor` (session.log), `SHELL_FOREGROUND`
   (compositor.log).
5. **CI/docs.** In the smoke job build the session payload into
   `_deps/playos-tools/sdk/session` (`PLAYOS_SESSION_OUT=...`; SDK root
   `_deps/playos-tools/sdk`), check out `playos-samples`, build `sdk-reference` with
   `playos build --profile session`, then add an `--extended` capture run, a reduce-motion
   run and one `--game` lifecycle run (~40 s extra; artifacts uploaded). Document the new
   flags in README/AGENTS; no new C suite (ctest stays 42/42, flags 41).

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
- [x] Extra debug captures pass PNG/log validation headlessly (distinct hashes, no crashes)
      through the committed `--extended` driver path and CI.
- [x] Reduce-motion captures launch and pass; splash logs the skipped marker; captures are
      recorded in the report.
- [x] Scripted game launch/exit session shows `GameStarted`/`GameExited` and returns to
      `SHELL_FOREGROUND` (logs), with a screenshot captured.
- [x] Existing 10-screen smoke and `ctest` counts unchanged; docs/AGENTS updated for the new
      driver flags.

**Implementation (2027-01-02):** `playos-shell` `5001ebb`, `playos-init` `1bbab27`, pin
`playos-refdistro` `24cf13d`:
- `screen_splash.c` logs `boot splash skipped (reduce motion)`; `smoke-session.py` adds
  `--extended` (35 captures = default 10 + 25 extra; `--screens` accepts all names),
  `--reduce-motion` / `--seed-settings FILE` (writes
  `data/profiles/default/settings/settings.json` before launch), `--game DIR [--game-build-dir]`,
  `--terminate-after`, and repeatable `--expect-log` / `--expect-compositor-log`.
  `session_harness.py` gains `proc_children()`, `session_pids()` and
  `send_control_json()` (PLOS `u32` LE magic `0x504C4F53` + LE length + JSON on
  `SOCK_SEQPACKET`); `soak-session.py` reuses `session_pids()`.
- **Lifecycle flow (deviation from the pre-review plan):** the CLI's `--launch` fires right
  after `entering main loop` and can race the shell's first presented frame — with the game
  foreground before that first swap, the shell blocks in its first frame until the game exits
  (observed 8–29 s stalls). The driver starts the session **without `--launch`**, takes a
  baseline `SIGUSR1` screenshot to confirm the shell is presenting, sends `LaunchGame` itself
  over `control.sock`, waits `async: game started`, sleeps `--terminate-after`, sends
  `TerminateGame`, waits `async: game exited` + compositor `-> SHELL_FOREGROUND`, then sends a
  second `SIGUSR1` and validates the PNG. 3/3 local runs passed in ~2.8–2.9 s each.
- **playos-init fix:** `finish_game()` classified any signal as a crash, so `TerminateGame`
  (SIGTERM) emitted `GameCrashed` instead of `GameExited`. Added a `terminating` flag in
  `struct playos_session` (set by `session_terminate_game`, cleared at launch/reap) so a
  user-requested terminate emits `GameExited`; real signals/non-zero exits still crash.
  `playos-init` `ctest` 20/20; pin bumped.
- **Duplicate handling:** extended captures allow the semantically identical pairs
  `login == users` and `games_search == games_nomatch` (empty session), printed as `NOTE`;
  `--reduce-motion` skips the pairwise-unique check because `splash` intentionally equals
  `users` there.
- **CI:** smoke job builds the payload into `_deps/playos-tools/sdk/session` (SDK root =
  `_deps/playos-tools/sdk`), checks out `playos-samples`, builds `sdk-reference` for session,
  and adds `--extended`, `--reduce-motion --screens splash,users,home,media` and `--game`
  lifecycle steps.
- **Verification:** default smoke 10/10; extended 35/35; reduce-motion 4/4 with splash marker;
  lifecycle 3/3 with `async: game started`/`exited` + `GAME_FOREGROUND -> SHELL_FOREGROUND`;
  shell `ctest` 42/42, flags 41, wiring 24, `PLAYOS_WERROR=ON` clean, license/strings/subset
  checks OK; playos-init `ctest` 20/20. Remote CI on `5001ebb`:
  `Shell verify` run
  [53282966015](https://github.com/PlayOS-Foundation/playos-shell/actions/runs/53282966015)
  success (verify/werror/sanitize/smoke incl. extended, reduce-motion, lifecycle and soak);
  `license-check` run
  [53282966072](https://github.com/PlayOS-Foundation/playos-shell/actions/runs/53282966072)
  success. Closes the session half of the P1–P3 smoke parked items; OSK text-entry flows stay
  in P4-S4, device evidence in P4-S2.

**Verification:** `smoke-session.py --extended` (25/25 pass), `--reduce-motion --screens
splash,users,home,media` (4/4 with splash marker), `--game <sdk-reference> --no-build
--terminate-after 0.5 --expect-log 'async: game started' --expect-log 'async: game exited'
--expect-compositor-log '-> SHELL_FOREGROUND'` (screenshot + lifecycle logs), default
10-screen smoke 10/10, `ctest` 42/42 unchanged.

**Gotchas:** every preset logs the final `debug screen override: <name>` (including tab
aliases); `--no-overlay` is kept for all captures (no OSK); seeding settings requires the
`data/profiles/default/settings/settings.json` path before CLI start (`settings_load` runs
before `screen_splash_enter`, `main.c:1598`/`:1710`, so reduce-motion skips splash); the
control frame is `u32` host/little-endian magic `0x504C4F53` + `u32` LE body length + JSON
body (`le32_encode(PLAYOS_IPC_MAGIC)` — not ASCII `"PLOS"` bytes on the wire), sent on
`SOCK_SEQPACKET` via same-uid peer check; a game without a Wayland surface leaves the
compositor in `GAME_STARTING` (there is no first-frame timeout yet), so the fixture must be
a real libplayos client; `--screenshot` with `--launch` races game termination, hence the
driver-side SIGUSR1 path; extended captures add ~1.3 s each (25 ≈ 33 s).

---

## P4-S2 — ROG Ally device validation lane

**Goal:** close the device-only parked checks on the live ROG Ally (`192.168.0.115`, devd/MCP
+ root SSH when online).

**Covers:** P1-S1/S2, P3-S4 device, P1–P3 device smoke items · **Status:** implemented
2027-01-02 — device validation complete on the Ally (deployed `5001ebb` bind sha
`3873ca6…`; real s2idle resume verified 2027-01-02 with human wake — findings fixed in
`playos-samples` `8085cb4` and `playos-shell` `1205462`). **Autonomous:**
partly — devd `dev_test`/`dev_input`/`dev_screenshot`/`dev_stream`/`dev_perf`/`dev_config` and
root SSH are scriptable without user interaction; real s2idle suspend/resume needs a human to
wake the unit, and flashing/repartitioning always needs explicit authorization.

**Pre-implementation facts (verified 2027-01-02 before coding):**
- `shell_input_init()`/`shell_input_poll()` live in `src/input.c`; headless sessions have
  **no gamepad**, so init returns `-1` (main logs and continues) and poll early-returns when
  no device fds exist — script parsing/injection bypass both.
- `shell_switch_screen()` (`src/main.c`) is the single transition point; the idle `poll()`
  wait uses `PLAYOS_IDLE_FRAME_INTERVAL`; `smoke-session.py::_session_env()` reaches the shell
  through `playos session` (`PLAYOS_DEBUG_*` proven by P3-S4); a fresh session has an empty
  `screenshots/` dir, so the Gallery delete-confirm flow needs a seeded PNG; baseline was
  `ctest` 42/42, flags 41.
- Device `dev_input` (uinput) already covered non-OSK flows in P4-S2; OSK text-entry flows
  stay overlay-dependent.

**Decisions locked:**
1. **Reachability + parking.** Start with `dev_targets(refresh=true)` and a short-timeout
   `dev_status`/SSH probe; if the Ally is offline, record `PARKED: ally offline` in the
   close-out (no device change, no failure). Never flash/repartition or update the device
   without explicit user authorization.
2. **Build/deploy.** Rebuild with Buildroot (`make -C playos-refdistro/buildroot
   BR2_EXTERNAL=.../br2-external O=.../output/ally playos-shell-rebuild`), remove stale removed
   fonts from `output/ally/target/usr/share/playos-shell/assets/fonts/`, deploy MCP
   `dev_deploy(binary, assets, restart=true)`, verify `dev_status` (`shell_sha256` = built
   hash, new pid, bind mounts 2/2), `dev_doctor`, and shell log (`entering main loop`,
   `291 glyphs`). Keep `dev_rollback service=shell` as the rollback.
3. **Deterministic screen captures.** Over SSH write the debug name to
   `/data/config/shell-debug-screen`, `dev_restart shell`, wait for `entering main loop` +
   `debug screen override: <name>` in `dev_logs`, capture via `dev_stream` (host-side frames)
   or `dev_screenshot` + SSH pull, validate dimensions/non-blank/hash locally; clear the file
   and restart the shell at the end. Capture names map to the parked device items:
   - P1-S3 Settings/shader: `settings`, `appearance`, `display`, `audio`, `power`, `input`,
     `bluetooth` (check shader compile lines in shell log for "shader smoke").
   - P1-S4/P2-S2: `library`, `time`, `profile`, `media`, `network`, `store_sources`, plus
     Library sidebar via `dev_input` (`WEST`/X) and profile switch from `users`/top bar.
   - P1-S5/P2-S1/P2-S6: `installer_confirm`, `recovery_confirm`, `system` with `power_confirm`
     via `dev_input` hold; toasts via actions (e.g. Store unavailable/Library sort).
   - P3-S1: `installer`, `gallery`, `users`, `system` (plus `dev_input` gallery/users actions
     where keyboard/OSK allows; OSK text-entry is best-effort with `kind=keyboard`).
   - P2-S5 trusted event flow: `dev_games launch`/`terminate` + logs (`async: game started/
     exited`).
4. **Input injection.** `dev_input action=attach` once per flow; press `value=1` / release
   `value=0` with `hold_ms` (or `playos-dev` `input seq` for timed sequences); keep the virtual
   pad attached across captures; `action=destroy` only at the end followed by `dev_restart
   shell` (fd hung-up gotcha).
5. **Reduce-motion captures (P2-S3).** `dev_config set reduce_motion true` + `dev_restart
   shell`, capture `splash` (clear debug file; normal boot) and `home`, `users`, `media`;
   restore `reduce_motion false` + restart afterwards.
6. **On-Ally scan timing (P1-S1).** Measure boot-to-`entering main loop` and screen/probe
   latencies from `dev_logs` timestamps (start shell, enter `library`/`storage`/`installer`,
   record timestamp deltas + `dev_perf` frame p95/CPU); record numbers, confirm no render-thread
   stall; no code change expected.
7. **s2idle (P1-S2/P3-S4).** Trigger only when the user is present to wake the unit (device
   suspension drops SSH/devd); after wake verify `system resumed after` log, audio reinit,
   evdev recovery and timer behavior; otherwise park with the human-wake reason.
8. **Evidence + cleanup.** Record deployed SHA, suite results, screenshot paths/hashes/OCR
   notes, perf numbers and latency deltas in the close-out; do not commit device PNGs; finish
   with debug file removed, `reduce_motion` restored, virtual pad destroyed + shell restarted.

**Work packages:**
- **P4-S2-T1 Reachability + deploy current build.** Probe device; rebuild Ally shell at the
  current commit; clean stale assets; `dev_deploy`; verify status/doctor/logs.
- **P4-S2-T2 Suites and per-screen/state captures.** Run `dev_test suite=smoke` (+
  `shell-scenes` if reasonable); capture the screen matrix in decision 3 via debug file +
  `dev_stream`/SSH pull; record hashes and OCR checks.
- **P4-S2-T3 Input-driven states.** Confirm/toast holds, Library sidebar/profile switch, game
  launch/exit lifecycle, keyboard/OSK best-effort flows.
- **P4-S2-T4 Reduce-motion + timing + suspend.** Toggle `reduce_motion` via `dev_config`,
  capture; measure scan/boot timing; run s2idle only with user assistance.
- **P4-S2-T5 Evidence/close-out.** Record everything in the sprint close-out; clean device
  state; update memorymap.

**Progress (2027-01-02, autonomous):**
- Earlier online pass: rebuilt `playos-shell` for the Ally, cleaned stale full TTFs, deployed
  via `dev_deploy` (`b80d6a0…`, new pid, bind mounts 2/2); shell log showed `291 glyphs` loaded
  and `entering main loop`; `dev_doctor` all checks OK.
- Terminated the leftover foreground sample game (`com.playos.sample-jungle-cave`, blocking
  screenshots); `dev_screenshot` then succeeded (1920×1080, 254,540 B, sha256 `01270de9…`).
- `dev_test suite=smoke` passed (user-picker screenshot + bench: 22.79 fps avg, p50 16 ms,
  p95 20 ms, CPU 6.99%, 114 frames/5 s); `dev_perf`: shell RSS 49.9 MB, compositor 40.7 MB,
  overlay 47.9 MB, GPU 42 °C / 800 MHz / 13% busy.
- Device went offline, then came back after an external reboot (new `boot_id`; bind
  mounts cleared; current shell sha `7ab93063…`, devd/doctor healthy, idle users 1 fps).
  P4-S2 must redeploy the current build before per-screen captures.

**Close-out (2027-01-02, Ally online):**
- **Deploy (T1):** rebuilt `playos-shell` for the Ally from `5001ebb`
  (`make -C playos-refdistro/buildroot ... playos-shell-rebuild`), removed stale removed
  fonts from `output/ally/target/usr/share/playos-shell/assets/fonts/`, deployed via
  `dev_deploy` (new pid, bind mounts 2/2, `shell_sha256=3873ca629abc…`), `dev_doctor` all
  checks OK, log `291 glyphs` + `entering main loop`; `dev_test suite=smoke` passed (bench
  45.33 fps avg, p50 16 ms, p95 20 ms, CPU 6.48%; re-run after cleanup 31.09 fps avg — the
  window mixes busy and 1 fps idle frames; `min_fps: 0.5` threshold passes).
- **Static matrix (T2):** 25/25 presets captured 1920×1080 via `/data/config/shell-debug-screen`
  + `dev_restart shell` + `shot --out` (local `/tmp/p4s2-captures/`, `captures.json`):
  `settings`, `appearance`, `display`, `audio`, `power`, `input`, `bluetooth`, `library`,
  `time`, `profile`, `media`, `network`, `store_sources`, `installer`, `installer_confirm`,
  `recovery_confirm`, `system`, `gallery`, `users`, `trophies`, `leaderboard`, `account`,
  `developer`, `storage`, `splash`. All non-blank; OCR spot-checks matched (e.g. Storage
  "Internal 466.8 GB free of 493.9 GB / Card Unavailable"); shader compile lines present.
  Observation: `installer_confirm` rendered the same "No suitable internal disk found." card
  as `installer` (identical sha `c2bb4cfa…`) because the async disk probe overwrote the
  debug preset's synthetic 1-disk confirm state — debug-preset race, no product impact.
- **Input flows (T3, `/tmp/p4s2-flows/`):** Library `NORTH` → toast "Library sorting is not
  available yet" (`949cbadd…`); `WEST` → sidebar "Search games… FILTERS" (`33cb8f9e…`); Users
  `DPAD_RIGHT` switched profile (`2b5a0681…`→`8fd55cf3…`); Home `DPAD_UP`+3×`DPAD_RIGHT`
  +`SOUTH` → User Profile (`8642fd0c…`); recovery confirm modal rendered ("Factory reset? /
  Erases games, saves, screenshots and settings."), timed mid-hold capture (`input_seq`
  press + `wait 1200`, `SIGUSR1` at 0.75 s) showed the gauge ~49 % filled (`4533a0b1…`),
  `EAST` cancel returned to Recovery root (`2b252957…`); game lifecycle: `games launch
  com.playos.sdk-reference` → `async: game started` + audio release, capture shows "PlayOS
  SDK Reference 1.0.3" (`76a0a5b5…`, game metrics 53.27 fps / p95 20 ms), `games terminate`
  → `async: game crashed` on SIGTERM (observation: signal termination is reported as a
  crash) + audio re-acquire, shell back on users (`2b5a0681…`), `games list` running=false.
- **Reduce-motion (T4):** `dev_config set reduce_motion true` did not reach the shell.
  Finding: `playos-devd` `config`/`config_set` parse/save the raw settings file root
  (`settings_parse_file`, `main.c:3231`/`:3420`), while the shell reads a crc-wrapped
  `playos-store` envelope (`data` payload) — `config get` only returns
  `hdmi_mode`/`profile_id` and `config set` writes a stray top-level key. Validated through
  the shell UI instead: debug `appearance` → 8×`DPAD_DOWN` (Reduce motion) → `SOUTH`:
  payload `reduce_motion=true`; normal boot logs `boot splash skipped (reduce motion)`;
  captures `rm_boot` (`2b5a0681…`), `rm_home` (`71a5776c…`), `rm_media` (`f3f4bf1b…` =
  static media hash); toggled back to `false` (shell save rewrites a clean envelope).
- **Timing/perf (T4):** shell start→`entering main loop` 444–564 ms across 6 restarts (window
  ready +380–498 ms, fonts/init 40–70 ms); `devd` restart request wall 1.77/1.84/2.24 s; boot
  → shell start 6.81 s → main loop 7.81 s uptime; idle settings scene 1.0 fps (S14 P4 idle
  throttle, expected), shell RSS 49.7 MB, no render-thread stalls.
- **s2idle (2027-01-02):** triggered via control-socket `Suspend`; human power-button wake
  after ~164 s: dmesg `PM: suspend entry (s2idle)` / `PM: suspend exit`; init
  `s2idle suspend entered/completed (mem_sleep=[s2idle])`, `system resumed`, network
  recovered in 13.4 s, card re-probed/remounted read-only, clock plausible, zero
  oops/BUG/hung-task. The shell (backgrounded behind the game) logged
  `system resumed after 123.0s suspend` + audio defaults once the game exited. Findings:
  (a) the game's audio stream was silent after wake — s2idle resets the CS35L41/HDA
  hardware; the app got `RESUME` but didn't reopen its ALSA device; fixed in
  `playos-samples` `8085cb4` (audio-sine/audio-module/metracker reopen on `RESUME`;
  verified on the Ally: log `audio device reopened after resume` and an audible tone
  resumed after suspend/wake with audio-sine; second wake network recovered in 10.6 s); (b) restarting
  the shell while a game was already foreground blocked it in its first Wayland frame
  — fixed in `playos-shell` `1205462` (startup reads `game_pid` from QueryStatus and
  starts suspended).
- **Cleanup:** debug file removed, `input destroy`, shell restarted (normal users picker,
  `2b5a0681…`), `reduce_motion=false`, `dev_doctor` OK (`shell_hash 3873ca6…`,
  `bind_mounts 2/2`). Device left with the current bind-mounted build.

**Acceptance criteria:**
- [x] Current shell build runs on the Ally; devd doctor/smoke suite green (online pass).
- [x] Screenshot/stream evidence for every parked device screen/state (25/25 static presets,
  current commit build).
- [x] Confirm/toast/reduce-motion states exercised: confirm modal + mid-hold gauge and toasts
  via `dev_input`; reduce-motion via shell UI `dev_input` (`dev_config` defect above).
- [x] Real suspend/resume verified (2027-01-02, human wake; the audio-reopen finding is
  fixed in playos-samples `8085cb4`).
- [x] Reachability park recorded when offline; no debug file, `reduce_motion` or virtual pad
  left dirty at the end.

**Verification:** `dev_status` shows the deployed `shell_sha256` and 2/2 bind mounts;
`dev_doctor` + `dev_test suite=smoke` green; each captured screen listed with path/hash/OCR
result; `dev_perf`/timing numbers recorded; device state restored and checklist complete;
or an explicit `PARKED: ally offline` if the device stays unreachable.

**Gotchas:** the device can be offline/asleep between sessions (probe first, park if
unreachable); Buildroot install does not delete removed assets (old Plex/Ubuntu TTFs lingered);
a foreground game blocks shell screenshots (`dev_games terminate` first); debug-screen file is
dev-image only and requires a shell restart; deleting it + restart returns to normal boot;
`dev_input destroy` while the shell runs leaves a hung-up fd (restart shell after); `dev_config
reduce_motion` is per active profile and must be restored; `dev_screenshot` returns only
metadata/device path — use `dev_stream` or SSH to get bytes; `dev_status`'s `build_info.shell`
reports the image SHA, not the bind-mounted binary (`shell_sha256` is authoritative).

---

**Residual parked / follow-ups after close-out (2027-01-02):**
- **ext4-mount variant** — verified 2027-01-02 on QEMU (`qemu-boot-check.sh --sdcard` ext4
  image → `removable state=mounted device=/dev/mmcblk0 fs=ext4 label=PLAYOSEXT`) and on the
  Ally (healthy 512 GB card formatted ext4 label `PLAYOSEXT` → mounted `ro,relatime,norecovery`,
  fixture readable). No filesystem variant remains parked. `unsupported` and
  `error` states are verified on the Ally via reversible header tests.
- **`playos-devd` `config`/`config_set` envelope mismatch** — fixed in refdistro `d5a9f97`
  (devd now reads/writes the `playos-store` `data` payload and recomputes the CRC32).
- **`installer_confirm` debug preset race** — fixed in `playos-shell` `c4a4d9c` (debug
  override invalidates the pending async disk probe generation).
- **S2idle Wi‑Fi L2 follow-up** — a second wake recovered DHCP in 10.6 s but the station was
  TX-only until a manual reconnect; fixed in `playos-init` `8fca4c7` (gateway ARP probe after
  resume, stack restart on failure, gotcha G-063). Re-validated on dev-v0.3.59 (suspend/resume:
  ARP probe detected the dead L2 path, restarted the stack twice, connectivity returned);
  `playos-init` `ecb1d4d` adds a 3-attempt ARP retry before failing/restarting (802.11 scan
  windows can drop a single 800 ms probe).
- **Non-device checks** — `/data` selection/live-USB/installer non-regression rests on
  host/QEMU suites; production Ally image build run `53309387353` succeeded
  (debug-free verify + QEMU boot-check).

---

## P4-S3 — Remote CI verification and green runs

**Goal:** make the GitHub Actions checks actually run green and close the CI parked items.

**Covers:** P1-S6, P3-S2..S5 remote CI · **Status:** implemented 2027-01-02 (`playos-shell`
`d8d611b`, `d5f58d4`, `5001ebb`; refdistro `a96b0af`, `24cf13d`, `cb4d1d7`; playos-tools
`912cbe2`; `Shell verify`/`license-check`/device-test runs green), readiness re-verified
2027-01-02. **Autonomous:** yes — `gh` is authenticated on this host; workflows trigger on
push or `workflow_dispatch`.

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

**Readiness review (2027-01-02):**
- Latest shell runs on `5001ebb` (P4-S1 tree): `Shell verify` run
  [53282966015](https://github.com/PlayOS-Foundation/playos-shell/actions/runs/53282966015)
  success (verify, werror, sanitize, smoke — 10-screen matrix, resume-sim, extended 35-capture,
  reduce-motion, game lifecycle, 120 s soak); `license-check` run 53282966072 success.
  `playos-init` `1bbab27` license-check run 53282962627 success.
- Refdistro workflows on `24cf13d`: `license-check` + `Device Profile Export Check` success;
  the scheduled self-hosted `PlayOS Device Test` run 53284663310 failed at 10:28 (screenshot
  timeout, then bench scene `home` at 1 fps/100% CPU — the device rebooted during/around that
  window: new `boot_id`, uptime reset, bind mounts cleared, shell sha changed). A manual
  `workflow_dispatch` run 53287169393 then failed on an idle shell for a different reason:
  `tools/playos-dev/suites/smoke.json` still demanded `bench min_fps: 5` while the shell
  intentionally idles at 1 fps (S14 P4).
- Fixed the stale suite threshold in `playos-tools` `912cbe2` (`smoke.json min_fps` 5 → 0.5,
  matching `bench-smoke.json`/`shell-scenes.json`), bumped the pin in refdistro `cb4d1d7`, and
  re-ran `PlayOS Device Test` (`workflow_dispatch` run
  [53287282414](https://github.com/PlayOS-Foundation/playos-refdistro/actions/runs/53287282414)):
  **success** (preflight, smoke suite, artifact scan/upload).
- Residual risks (re-verified 2027-01-02): shell-verify dependency checkouts now resolve
  `versions.lock` pins (`playos-shell` `c4a4d9c`); the self-hosted device-test workflow now
  parks cleanly when the Ally is unreachable (`playos-refdistro` `d5a9f97`); `checkout@v4`/
  `upload-artifact@v4` still emit non-fatal Node 20 deprecation annotations (GitHub forces them
  onto Node 24); image build workflows remain manual by design (`workflow_dispatch`/tags).

---

## P4-S4 — Input injection and interactive navigation smoke

**Goal:** make button/interaction smoke testable without a physical controller, then cover the
flows that debug-screen selection cannot reach.

**Covers:** P3-S2 navigation, P2-S4 matrix, interaction flows · **Status:** implemented
2027-01-02 (`playos-shell` `5e612e2`, pin `playos-refdistro` `84b553b`): `ctest` 43/43,
`check-test-flags` 42, all five scripted flow scripts pass in local headless sessions + the
default capture path is unchanged. **Autonomous:** yes for headless development/tests; the
device `dev_input` non-OSK path was already exercised in P4-S2; OSK text-entry flows remain
overlay-dependent.

**Readiness facts (verified 2027-01-02):**
- `src/input.c` owns `shell_input_init()` (`:783`) and `shell_input_poll()` (`:1315`);
  `shell_input_button_pressed()` (`:1414`) consumes both `controller_prev`→`controller` edges
  and `s->buttons_pressed` (`include/shell.h:179-180`), and `last_input_activity` is
  `shell.h:230`. Scripted input is implemented in `src/input_script.[ch]` (`5e612e2`).
- `shell_switch_screen()` is `src/main.c:1116`; it now logs `shell: screen -> <scene>`
  using `shell_screen_scene()` (`5e612e2`).
- The idle-skip poll is `src/main.c:2014-2025` (`PLAYOS_IDLE_FRAME_INTERVAL` plus
  `shell_wait_for_events()` at `:450`); the suspended-behind-game wait is `main.c:2127`
  (1000 ms, untouched).
- `tools/smoke-session.py` already has `--extended`, `--screens`, `--reduce-motion`,
  `--seed-settings`, `--game`, `--resume-sim`, `--expect-log` and `--expect-compositor-log`
  (`:601-635`); `_session_env()` (`:224`) sets `PLAYOS_DEBUG_SCREEN`/`PLAYOS_DEBUG_RESUME_S`.
  `tools/session_harness.py` inherits `os.environ` into the session. There is no
  `--input-script`, `--seed-screenshot`, `--seed-game` or `tools/input-scripts/` until
  P4-S4 added them together with the navigation/settings/library-detail/hold-confirm CI
  steps (`5e612e2`).
- Baseline was `ctest` 42/42 and `check-test-flags.sh` 41 executable test targets; P4-S4
  adds `test_input_script` → `ctest` 43/43, flags 42.
- Device `dev_input` (uinput virtual pad + `input_seq`) already exercised non-OSK flows on the
  Ally in P4-S2 (Library toast/sidebar, profile switch, recovery confirm/cancel, game
  lifecycle); OSK text-entry (Users add/rename, Store source add, search) is not covered
  headlessly.
- **Critical headless detail (drove the implementation):** the session has **no gamepad
  device**. `shell_input_init()` returns `-1` at `src/input.c:846` when `evdev_fd < 0`
  (main.c logs a warning and continues), and `shell_input_poll()` early-returns at
  `src/input.c:1391` when `evdev_fd < 0 && reserved_fd_count == 0 && touch_fd < 0 &&
  !touch_path[0]`. The script parser must therefore run before that `return -1` (or not
  depend on a gamepad) and injection must happen **before** the early-return guard (or
  the guard must consider an active script). Injecting only at the end of
  `shell_input_poll()` would silently no-op in every headless session.
- **Env propagation verified:** `smoke-session.py::_session_env()` → `playos session`
  (`playos-tools/sdk/py/playos_cli/session.py` copies the env into `shell_env`) reaches the
  shell (already proven by `PLAYOS_DEBUG_SCREEN`/`PLAYOS_DEBUG_RESUME_S`); setting
  `PLAYOS_DEBUG_INPUT_SCRIPT` there works without new IPC.
- **Hold-confirm fixture requirement:** a fresh session data root has an empty
  `screenshots/` directory (`gallery_scan()` finds 0), so the Gallery delete-confirm flow
  (`screen_gallery.c:602` NORTH opens `confirm_kind=1`; `screenshots` are deleted only if
  the hold completes; B cancels) needs a seeded PNG in
  `<root>/data/profiles/default/screenshots/playos-<epoch>.png`. Add a tiny fixture seed to
  the driver (e.g. `--seed-screenshot`) or use the Users delete confirm on a seeded
  non-active profile; do **not** use System/Recovery/Installer confirms (destructive).
  Hold timings: `shell_hold_confirm_update(..., SHELL_HOLD_CONFIRM_DEFAULT_S)` 1.5 s —
  cancel with a 0.4 s `SOUTH` press, complete with ~1.6 s (release resets the gauge, so
  the check is the action log after the hold, not a mid-hold screenshot).
- Scene names come from `shell_screens.def` (`library`, `settings`, `gallery`, `home`,
  …) via `shell_screen_scene()`; `shell_switch_screen()` (`main.c:1116`) is the single
  place to log `shell: screen -> <name>` (`main.c:2075` already uses
  `shell_screen_scene(s->current_screen)` for PERF).

**Decisions locked:**
1. **In-process scripted input (no uinput).** Env `PLAYOS_DEBUG_INPUT_SCRIPT=<file>` is parsed
   once in `shell_input_init()` into a fixed array (`SHELL_INPUT_SCRIPT_MAX` 256 events, no
   malloc); format: one event per line `<t_ms> press|release <BUTTON>`, `#` comments, absolute
   milliseconds from the first `shell_input_poll()`. Tokens map to `PLAYOS_BUTTON_*`
   (`SOUTH/EAST/WEST/NORTH`, `DPAD_UP/DOWN/LEFT/RIGHT`, `L1/R1/L3/R3`, `START/SELECT`,
   `SYSTEM/QUICK_MENU`; `POWER` excluded). Unknown lines warn and skip; unset env is a no-op
   (production unaffected). Clear the env when unset in the smoke driver.
2. **Pure parser + suite.** Put parsing/due checks in `src/input_script.[ch]`
   (`shell_input_script_parse`, `shell_input_script_due`) with `tests/test_input_script.c` via
   `add_shell_test()` → `ctest` 43/43, `check-test-flags` 42.
3. **Injection point and wakeups.** In `shell_input_poll()` after evdev draining, apply due
   events (set `controller.buttons` + `buttons_pressed` for presses, clear the bit on
   release, update `last_input_activity`; log `input: script <press|release> <NAME>`); add
   `shell_input_script_wait_ms()` and cap the idle-skip poll timeout (`main.c:2020-2025`) so
   scheduled events fire on time. No change to the suspended-behind-game wait.
4. **Transition visibility.** Log `shell: screen -> <scene>` in `shell_switch_screen()`
   (`shell_screen_scene`, low-volume INFO) so scripts assert navigation via `--expect-log`
   (which already exists in `smoke-session.py`).
5. **Driver and fixtures.** Add `--input-script FILE` to `smoke-session.py` (set
   `PLAYOS_DEBUG_INPUT_SCRIPT` in `_session_env()`, drop it when unset; require the standard
   markers) and use the existing `--expect-log`. Flow scripts live in `tools/input-scripts/`
   (navigation: `home→library→detail→back`; toggles: Settings appearance/text-size;
   hold-confirm cancel vs complete using a seeded screenshot in an isolated session root
   with 1.6 s vs 0.4 s `SOUTH` holds; gallery non-OSK actions). Add a minimal fixture seed
   (e.g. `--seed-screenshot` writing a valid PNG under
   `<root>/data/profiles/default/screenshots/playos-<epoch>.png`) so the delete confirm has
   an entry. CI adds one navigation capture + one hold-confirm capture step to
   `.github/workflows/shell-verify.yml`'s `smoke` job.
6. **OSK-dependent flows deferred.** Users add/rename, Store source add/remove, and search
   text entry need the overlay OSK; keep them out of the `--no-overlay` headless scope
   (device/overlay follow-up, not P4-S4).

**Implementation (2027-01-02, `5e612e2`):**
- `src/input_script.[ch]` + `tests/test_input_script.c` (`add_shell_test(input_script)`):
  pure parser/scheduler for `<t_ms> press|release <BUTTON>` (comments, 256-event fixed array,
  stable timestamp sort, bad-line/overflow counting, `POWER` excluded). `shell_input_init()`
  parses `PLAYOS_DEBUG_INPUT_SCRIPT` before the no-gamepad `return -1` and clears controller
  state there; `shell_input_poll()` ignores the no-device early return when a script is loaded
  and injects due events (press sets the held bit + `buttons_pressed`, release clears the bit,
  both update `last_input_activity`, logs `[input] script press|release NAME`).
- `src/main.c`: `shell_switch_screen()` logs `screen -> <scene>`; the idle `poll()` wait is
  capped at the next scripted event; `shell_input_script_screenshot_ready()` defers the SIGUSR1
  capture until all scripted events plus `SHELL_INPUT_SCRIPT_SETTLE_MS` (300 ms), and the wait
  is capped at 50 ms while a request is pending.
- Observability logs added for scripted assertions: gallery `screenshot deleted` /
  `delete cancelled`; settings appearance `palette ->`, `accent ->`, `status bar ->`,
  `reduce motion ->`, `ui sounds ->`, `waves & stars ->`, `text size ->`.
- `tools/smoke-session.py`: `--input-script FILE` (sets/clears `PLAYOS_DEBUG_INPUT_SCRIPT`
  with an absolute path), `--seed-screenshot` (valid 8×8 RGB PNG at
  `data/profiles/default/screenshots/playos-1700000000.000.png`), `--seed-game` (manifest-only
  `smoke-fixture` in `data/games/smoke-fixture/`); both are recorded in `report.json`.
- `tools/input-scripts/`: `nav-home-library.txt` (home→library→home→library),
  `nav-library-detail-back.txt` (library→game detail→home, needs `--seed-game`),
  `settings-appearance.txt` (hub→appearance→palette/reduce-motion/text-size→home),
  `gallery-hold-complete.txt` (1.8 s hold deletes the seeded screenshot),
  `gallery-hold-cancel.txt` (0.4 s hold then B cancels, second B returns home).
- `.github/workflows/shell-verify.yml` smoke job adds four steps: input navigation, settings
  flow, library-detail, hold-confirm complete + cancel captures (artifacts uploaded with the
  rest of `smoke-artifacts/`).
- Verified 2027-01-02: `ctest` 43/43, flags 42, wiring 24, strings OK; all five flow scripts
  PASS headlessly with expected logs/screenshots; default subset PASS without a script;
  `Shell verify` run `53326402114` green on `5e612e2` (verify/werror/sanitize/smoke). OSK
  text-entry flows stay out of headless scope (decision 6).

**Work packages:**
- **P4-S4-T1 Input path decision.** Implement the dev-only in-process timed-button hook in
  `src/input_script.[ch]` + `shell_input_init()`/`shell_input_poll()`; keep it env-gated
  (session/dev builds only). Parse before the no-gamepad return in `shell_input_init()` and
  inject before the no-device early return in `shell_input_poll()` so headless sessions
  (no evdev gamepad) actually receive scripted buttons.
- **P4-S4-T2 Scripted flows.** Non-OSK flows only: Library→Game Detail→back; Settings
  appearance toggles/text-size; hold-confirm cancel vs complete; Gallery non-OSK actions;
  assert screen transitions via logs and screenshots. OSK-dependent flows stay deferred.
- **P4-S4-T3 CI integration.** Add bounded scripted-input smoke run(s) to the
  `shell-verify.yml` `smoke` job with artifact upload; keep the existing debug-screen matrix.
- **P4-S4-T4 Device check.** `dev_input` non-OSK navigation/confirm flows were verified on
  the Ally in P4-S2; document the remaining device-only gaps (real controller hotplug/uinput,
  OSK text-entry flows) rather than duplicating P4-S2.

**Acceptance criteria:**
- [x] Dev-only input injection works in a headless session capture (no uinput required) with
      parser/due unit tests (`ctest` 43/43, flags 42).
- [x] Scripted flows trigger the expected `screen ->`/action logs and screenshots (five flows
      pass locally 2027-01-02; CI steps added).
- [x] CI covers navigation, settings, library-detail and hold-confirm complete/cancel flows
      (`shell-verify.yml` smoke job); `playos-shell/README.md` + `AGENTS.md` updated.
- [x] Device `dev_input` limitation (OSK text-entry flows) recorded; non-OSK device flows
      already covered in P4-S2.

**Verification:** `ctest` 43/43 + flags 42; scripted `smoke-session.py --input-script
tools/input-scripts/nav-home-library.txt --expect-log 'screen -> library'` passes; cancel
hold leaves modal active, complete hold fires the action log; default matrix/soak unchanged.

**Gotchas:** schedule times are relative to the first poll (after `entering main loop`);
the idle loop must cap `poll()` at the next event; `POWER` is excluded; injected presses set
both the held bit and `buttons_pressed`; keep scripts deterministic with
`PLAYOS_DEBUG_SCREEN`; strip `PLAYOS_DEBUG_INPUT_SCRIPT` when unset; hold-complete must
exceed 1.5 s and release resets progress (assert the action log, not a mid-hold image).

---

## P4-S5 — Localization follow-up and residual P4 closure

**Goal:** finish the P3-S5 localization tail (remaining literals, language UI, locale tables)
and fold in the two residual items left outside P4-S1–S4: OSK text-entry flows deferred by
P4-S4 and the dev-v0.3.60 ARP-retry-after-resume device check.

**Covers:** P3-S5 parked items · P4-S4 deferred OSK flows · P4-S2 ARP-retry follow-up ·
**Status:** implementation-ready (reviewed and re-verified 2027-01-02); implementing.
**Autonomous:** yes for localization code/tests/headless captures and for the Ally checks
while the device is online on dev-v0.3.60; wording QA benefits from a human pass and a
non-RTC wake would need a power-button press.

**Readiness facts (verified 2027-01-02):**
- `tools/check-strings.sh` reports `OK (9 audited, 31 allowlisted)`; the allowlist has 31
  files; 26 carry literal args in audited calls (234 calls, 172 unique strings) while
  `render_util`, `shell_bar`, `store_ui`, `ui_chrome`, `xmb_ui` have no literal args.
- `src/shell_strings.[ch]`: `SHELL_STR_COUNT` 115 ids; `shell_str_for_locale()` is an
  English-only stub, `shell_strings_lang_valid()` accepts only `"en"`; `shell_str()` only
  applies pseudo today. `PLAYOS_PSEUDO_LOCALE` and its test coverage already exist.
- Settings persist `"language"` (`src/settings.c:258-261`, `build_profile_json`);
  `apply_to_shell()` calls `shell_strings_set_locale(st->language)` (`:593`). No Appearance
  row yet. Appearance rows are Palette 0 … Text size 11, Font 12, Icon pack 13 with max
  cursor 13; `settings_font_open`/`settings_font_cursor` at `include/shell.h:303-304`.
- `tools/font-codepoints.txt` has 291 codepoints; `tools/subset-fonts.sh --check` exists.
  `tests/test_strings.c` asserts `"fr"` is invalid (`:79`, `:82`) and stub fallback (`:89`);
  these become registry/partial-locale cases (`"xx"`/`"EN"` remain invalid).
- **OSK residual:** `screen_users.c:243` (`users_open_osk`), `screen_store_sources.c:115`
  (`sources_start_osk`, 4 fields) and `screen_library.c:521` (`library_search_start`) call
  `playos_input_request_text()`. The OSK lives in `playos-overlay/osk.c` (LVGL); its keypad
  indev is driven by gamepad A/B + d-pad left/right (`LV_KEY_ENTER/ESC/LEFT/RIGHT`), and the
  overlay prefers the devd `PlayOS Virtual Gamepad`. `devd` provides `input`/`input_seq` via
  `/dev/uinput` (`caps.input` true on the Ally). Headless `--no-overlay` sessions have no
  overlay, so OSK flows stay device-only (P4-S4 decision 6).
- **Ally state:** online at `192.168.0.115` on **dev-v0.3.60** (image shell `c4a4d9c`, spec
  `c4dd7a2`); doctor green, but reports `bind_mounts 2/2 mounted` and shell sha `e5e3602…`
  (differs from the 0.3.60 image shell) — inspect/rollback binds before device evidence.
- **ARP residual:** `playos-init` `ecb1d4d` adds the 3-attempt gateway ARP probe in
  `playos_supervisor_network_resume()` and is pinned in 0.3.60 (`c77eb95`). Suspend is
  owned by init (`IPC Suspend` → `playos_suspend()` logs `suspend requested (s2idle)`,
  `s2idle suspend entered/completed`, `system resumed`). The Ally exposes
  `/sys/power/mem_sleep` `[s2idle]`, `/sys/power/state` `freeze mem` and a writable
  `/sys/class/rtc/rtc0/wakealarm` (RTC wake possible; human press otherwise). The 0.3.60
  log tail shows a running game (`com.playos.creepers-crawl`) and shell restart — clean that
  state before testing.

**Decisions locked:**
1. **Locale registry + lookup.** Add `shell_strings_lang_count()`/`shell_strings_lang_at()`
   descriptors `{id,label}` (`en` + partial `fr`); make `shell_strings_lang_valid()`
   registry-backed; implement `shell_str_for_locale()` over per-locale overrides with
   English fallback; make `shell_str()` resolve the active locale before pseudo expansion.
   Translate ≤20 well-known strings in `fr` (common values/About/Storage/font labels/Home).
2. **Appearance `Language` row.** Insert at cursor 13 (between Font 12 and Icon pack 14),
   raise the down bound to 14; add `settings_lang_open`/`settings_lang_cursor` and
   `settings_update_lang()` mirroring Font; reset `settings_lang_open` wherever
   `settings_font_open` resets (`:413`, `:779`, …); draw row/dropdown like Font and verify
   via appearance capture.
3. **Allowlist burn-down batches.** Batch A (16): `downloads_ui`, `screen_account_register`,
   `screen_developer`, `screen_gallery`, `screen_game_detail`, `screen_installer`,
   `screen_leaderboard`, `screen_library`, `screen_profile`, `screen_recovery`,
   `screen_splash`, `screen_store_detail`, `screen_store_downloads`, `screen_system_view`,
   `shell_bar`, `shell_probes`. Batch B (10): `screen_account`, `screen_media`,
   `screen_network_view`, `screen_store_sources`, `screen_system`, `screen_time`,
   `screen_trophies`, `screen_users`, `store_runtime`, `main`. Batch C (5): `render_util`,
   `screen_settings`, `store_ui`, `ui_chrome`, `xmb_ui`. Append strings to `SHELL_STRINGS`
   (new ids), replace audited-call literals with `shell_str()`, remove each file from the
   allowlist per batch; `check-strings.sh` stays green.
4. **No new suite.** Extend `tests/test_strings.c` (registry, partial `fr` fallback,
   placeholder safety; update invalid-`fr` cases) — `ctest` 43/43, flags 42 stay.
5. **Localization verification.** Seed `{"language":"fr"}` via smoke `--seed-settings` and
   capture `about,storage,home,appearance`; `subset-fonts.sh --check` stays green.
6. **OSK flows on device.** Keep headless smoke overlay-free; drive the Ally overlay OSK
   with devd virtual gamepad for Users add/rename, Store source add and Library search
   (d-pad left/right moves the LVGL key matrix, A enters, B escapes). Add only needed
   assertion logs, a reusable sequence file and the headless limitation.
7. **ARP retry device check.** Run a real s2idle cycle on 0.3.60 through the init `Suspend`
   IPC path (RTC `wakealarm` auto-wake if supported, else human power press), record init
   `post-resume`/ARP-probe/retry lines and post-wake connectivity, then restore binds/state.

**Work packages:**
- **P4-S5-T1 Allowlist burn-down.** Extract the 31 allowlisted files through `shell_str()`
  in Batch A/B/C order, shrinking/emptying `tools/check-strings.allowlist`.
- **P4-S5-T2 Language UI row.** Appearance `language` selector (registry-validated ids,
  English default, invalid → `en`); update settings/strings tests.
- **P4-S5-T3 Locale tables.** Partial `fr` table with English fallback, accents from the
  291-codepoint set, identical `%s`/`%llu` placeholders.
- **P4-S5-T4 Tests/docs.** Extend `strings` suite; keep `check-strings.sh` green; update
  AGENTS/README and `--seed-settings` capture docs.
- **P4-S5-T5 OSK text-entry device flows.** devd virtual-gamepad sequences for Users
  add/rename, Store source add and Library search; assert state/toast logs; capture evidence.
- **P4-S5-T6 ARP-retry device check.** Suspend/resume on dev-v0.3.60; capture init logs and
  post-wake connectivity.

**Acceptance criteria:**
- [ ] `tools/check-strings.allowlist` empty (or a short documented set) and
      `check-strings.sh` green (expected `OK (40 audited, 0 allowlisted)`).
- [ ] Appearance exposes the `language` selector; English remains default and unchanged.
- [ ] Partial `fr` renders sample screens (seeded session captures) with English fallback;
      `ctest` 43/43, flags 42, `subset-fonts.sh --check` green.
- [ ] OSK flows verified on the Ally via devd virtual gamepad (Users add/rename, Store
      source add, Library search) with logs/screenshots and the headless limitation noted.
- [ ] ARP retry verified on dev-v0.3.60: suspend/resume shows `system resumed` plus the
      gateway ARP probe/retry path and connectivity returns after wake.

**Verification:** batch-by-batch `check-strings.sh` + `ctest`; appearance capture fits the
Language row/dropdown; seeded `language:fr` captures show translated strings with English
fallback; `subset-fonts.sh --check` green; default English smoke 10/10 unchanged; Ally devd
OSK sequences with logs/screenshots; init suspend/resume log evidence for ARP retry.

**Gotchas:** remove each allowlisted file as it is migrated (script fails on unknown
entries); the five no-literal allowlisted files must either carry a real `shell_str()` use
or be dropped from the audited set; reset `settings_lang_open` everywhere the font dropdown
resets; `shell_str_for_locale()` is an existing stub (replace, do not duplicate);
`shell_strings_lang_valid("fr")` becomes valid (update negative tests); keep `%s`/`%llu`
placeholders identical between `en` and `fr`; avoid glyphs outside the 291-codepoint table
or run `subset-fonts.sh --update`; the overlay OSK only consumes gamepad A/B/left/right and
headless sessions have no overlay; clean the Ally's leftover binds, running game and shell
hash drift before device evidence.
