# playos-shell — Phase 1 sprint write-ups

> **scope** implementation-ready write-ups for the seven Phase 1 (Wave 1) sprints of the shell maturity plan ·
> **last-verified** 2027-01-01 (implementation-readiness review) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~8.9k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan). Every sprint below is a
**placeholder sprint**: it is not yet a `playos-spec/src/sprints/**` document and carries no spec
sprint number. Local IDs (`P1-S<n>`, tasks `P1-S<n>-T<k>`) hold until the sprint is scheduled.
Each write-up carries the implementation-readiness fields: observable primary outcome, locked
decisions, sequencing, required repositories, task breakdown with status, acceptance criteria,
test strategy and handover gotchas.

Phase 1 goal: stop render-thread stalls, close small correctness/validation gaps, restore
CI/test guard-rails, remove dead/no-op paths. Low risk, no architectural change; Phase 2 builds
on these cleanups.

## Handover (applies to all Phase 1 sprints)

- **First action:** `cd ~/playos && for d in playos-shell playos-refdistro playos-memorymap; do
  git -C "$d" status -sb && git -C "$d" log --oneline -3; done`.
- **Build and test:** in `playos-shell`: `cmake -B build -DBUILD_TESTS=ON && cmake --build build
  -j$(nproc) && ctest --test-dir build --output-on-failure` (needs `libplayos` + trusted IPC
  discoverable; see [`index.md`](index.md) §Build, test, run). Run
  `tools/check-screen-wiring.sh` when a screen/token surface changes.
- **Repo convention:** all Phase 1 code changes are in `playos-shell`; close-out bumps the shell
  pin in `playos-refdistro/versions.lock` and updates this map/`STATUS.md` when state changes.
  One commit per task, `shell: <imperative summary>`; workspace root is not a git repo.
- **Invariants:** C99, zero new warnings, musl-compatible; controller-only navigation
  (`B`=back, `A`=select); no `exit()` except unrecoverable init failure; screens implement
  `screen_NAME_enter/update/draw` (+ `hud_owns`); no blocking I/O on the render thread.
- **Gotchas:** `G-006` a stale Buildroot package/image can hide a fix — rebuild the package and
  verify the binary in the image; libraylib symbol drift (`rcore_playos.c` ABI) requires a
  matching raylib rebuild/bind before deploying; virtual-pad `input destroy` leaves the shell fd
  hung-up (restart the shell); reserved buttons on the Ally are momentary pulses.
- **Close-out task (last row of every sprint):** record evidence, bump the shell pin in
  `playos-refdistro/versions.lock`, update the shell module pages and `playos-memorymap/STATUS.md`
  if state changes. At scheduling, create the `playos-spec/src/sprints/` doc and register it in
  `SUMMARY.md` + `roadmap.md`.

---

## P1-S1 — Render-thread I/O sweep

**Goal:** remove file and device work from the render loop so frame time is not hostage to
`fopen`, `statvfs`, `mount` or `opendir`; keep every displayed value honest.

**Primary outcome:** no `*_draw()` path performs file/device I/O; Recovery, Library, System and
Installer render identical data without render-thread stalls, with a "Checking…/Scanning…" state
while probes run; Library shows `"Storage unavailable"` (never a fabricated GB value) on failure.

**Covers:** A1–A2, SHELL-05 · **Sequencing:** first in Phase 1, no prerequisites; gates
P3-S1-T1 (installer model feeds the probe) and P3-S1-T3 (recovery tail pure function).
**Status:** **implemented 2027-01-01** — `playos-shell` `ff7aaa6` (sweep), `playos-refdistro`
pin `a6931c9`; tasks P1-S1-T1..T6 done. Evidence below.

**Evidence:**
- `screen_recovery.c:237-278` — `recovery_draw_log_content()` opens, seeks and reads up to 8 KB
  of the log on **every drawn frame**; the equivalent tail-reader `recovery_log_tail()`
  (`:82-145`) exists but is never called.
- `screen_library_view.c:156-168,330` — `library_storage_text()` runs `statvfs(shell_data_dir())`
  inside `draw`; on failure it fabricates `"428 GB Free"` (`:166`).
- `screen_settings.c:333-354,378-410` — `settings_payload_on_device()` performs `mount()` and
  `umount()`; reached from `screen_system.c:309` on the Install PlayOS action.
- `screen_settings.c:243` — `settings_scan_update_bundle()` scans `/data/updates`; called from
  `screen_system.c:59` and `main.c:1897`.
- `screen_installer.c:137-175,259` — `installer_scan_disks()` scans `/sys/block` during
  `screen_installer_enter()`.
- Related (SHELL-05): `screen_storage.c:53-67` trusted query + `statvfs` on enter and 1 Hz poll;
  `screen_library.c:405-438` recursive size walk per installed game.

**Decisions locked:**
1. **Recovery log:** load the tail once when the content view opens (fix `recovery_log_tail()` or
   add `recovery_log_load()`) into shell state; `draw` renders cached lines; set
   `recovery_log_content = 1` only after a successful load.
2. **Storage lines:** cache the formatted free-space string in `shell_library_view_state`
   (and the Settings hub's storage summary), refresh on enter and at most every 5 s while
   visible; failure texts are exactly `"Storage unavailable"` (Library) and `"Storage
   overview"` (Settings hub) — no fabricated GB value.
3. **Async probes:** update-bundle scan, install-payload probe (incl. `mount()`) and installer
   disk scan run as one-shot `shell_probe` pthread jobs (`src/shell_probe.c`, orchestrated by
   `src/shell_probes.c`), started on the original trigger points — update-bundle on Check for
   Update + the `staged` event, install-payload on Install PlayOS, installer disks on Installer
   entry. Results are consumed in `shell_probes_tick()` (main loop) with a generation counter so
   stale replies are discarded (incl. the deferred offline-check path when a `no_network`
   result arrives while the bundle scan is in flight). No new trusted-IPC fields; the UI shows
   `scanning` / `checking` / "Scanning disks..." until ready; no `mount()`/`opendir("/sys/…")`/
   `opendir("/data/…")` on the render thread.
4. **Policy:** `*_draw()` performs no file/device I/O; `*_enter()` may start a probe but only do
   bounded `stat`-class calls. Allowed exceptions are listed in [`index.md`](index.md).

**Required repositories:** `playos-shell` (code+tests); `playos-refdistro` (pin);
`playos-memorymap` (docs).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S1-T1 | Recovery log cache loaded on enter; drop per-frame `fopen` | `playos-shell` | done |
| P1-S1-T2 | Library free-space cache + refresh timer + honest failure text | `playos-shell` | done |
| P1-S1-T3 | Async update-bundle / install-payload probes (no UI-thread `mount()`) | `playos-shell` | done |
| P1-S1-T4 | Async installer disk scan + loading state | `playos-shell` | done |
| P1-S1-T5 | Blocking-call audit + allowed-exception list | `playos-shell` | done |
| P1-S1-T6 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | done |

**Acceptance criteria:**
- [x] No `fopen`/`fread`/`statvfs`/`mount`/`umount`/`opendir("/sys/…")`/`opendir("/data/…")`
      executes from any `*_draw()` function (grep audit; exceptions listed and justified).
- [x] Recovery log content matches today's output and refreshes on re-entry; the file is read
      once per view open.
- [x] Library footer shows real free space without per-frame `statvfs`; failure shows
      `"Storage unavailable"`.
- [x] Update-bundle / install-payload / installer-disk states are unchanged but computed off
      the render thread; no input stall opening System/Install (host side verified; session/device
      smoke parked — see Implementation).
- [x] `ctest` 34/34 (new `shell_probe` suite), `check-screen-wiring.sh` green, zero new
      warnings.

**Test strategy:** host tests for extracted pure helpers (size/text formatting, recovery-tail
cache); session/device run with `PLAYOS_DEBUG_SCREEN=recovery|library|system|installer` opening
each screen, confirming no stall, idle stays ~1 fps (PERF scene) and capturing screenshots/logs;
full `ctest` + wiring guard.

**Implementation (2027-01-01):**
- `playos-shell` `ff7aaa6`: new `src/shell_probe.c/.h` (one-shot pthread probe + take/shutdown),
  `src/shell_probes.c` (update-bundle, install-payload, installer-disk jobs + `shell_probes_tick`,
  `shell_probes_busy`, `shell_probes_shutdown`), `src/io_util.c/.h` (pure `shell_tail_parse`,
  `shell_format_free_space_gb`, `shell_bundle_version_from_path`). Recovery log loaded once on
  opening the content view (dead `recovery_log_tail` reuses the same tail reader + parser);
  Library and Settings hub storage lines cached (5 s refresh, honest fallback text); System item
  values show `scanning`/`checking`; Installer shows "Scanning disks..."; `main.c` inits the
  probes, ticks them each loop, includes `shell_probes_busy` in the busy window and shuts them
  down cleanly; offline `no_network` handling defers to probe completion when the scan is in
  flight.
- Tests: new `tests/test_shell_probe.c` (tail parse incl. 16-line ordering/blank-skip/199-char
  truncation; free-space format; bundle version; probe start/busy/refuse-second/take/reuse/
  shutdown). `ctest` **33/33** at that commit (34 after P1-S2), `tools/check-screen-wiring.sh` OK
  (24 screens), build zero new
  warnings (only pre-existing `settings.c:850` format-truncation warning).
- Audit (T5): grep over `src/*.c` finds zero `fopen`/`fread`/`statvfs`/`mount`/`umount`/
  `opendir`/`readdir` calls in any `*_draw()` or draw-summary helper; remaining non-draw sites
  are recorded as allowed exceptions in [`index.md`](index.md) §Render-thread I/O policy.
- Close-out: `playos-refdistro/versions.lock` `PLAYOS_SHELL_COMMIT` bumped to `ff7aaa6`
  (`a6931c9`); module page, this write-up and `playos-shell/AGENTS.md` updated.
- **Parked:** session/device smoke (`PLAYOS_DEBUG_SCREEN=recovery|library|system|installer`
  screenshots + idle PERF check) and on-Ally install-payload/disk-scan timing were not run in
  this pass; no hardware behaviour change is expected since the same probes run in a worker.

**Out of scope / risk:** redesigning installer/update flows; trusted IPC contract changes; a
general thread framework. Risk: worker-thread result races — the generation counter pattern is
mandatory.

---

## P1-S2 — Input, signal and profile-id hardening

**Goal:** remove long-session edge hazards (suspend/resume udev churn, signal-path logging,
unvalidated profile ids) without changing happy-path behaviour.

**Primary outcome:** the signal handler only sets flag state (logged after loop exit); reserved
and touch fds reopen after device recreation; reserved nodes are opened once per device path
with no fd leak on re-init; an invalid profile id can never become `s->profile_id` or
`PLAYOS_PROFILE_ID`.

**Covers:** A3–A5 · **Sequencing:** independent, no prerequisites; P2-S5-T2 must preserve the
canonical validation when moving settings state. **Status:** **implemented 2027-01-01** —
`playos-shell` `a2c092e` (hardening), `playos-refdistro` pin `c1d41f6`; tasks P1-S2-T1..T6
done. Evidence below.

**Evidence:**
- `main.c:389-396` — `handle_signal()` calls `PLAYOS_LOG_I()` inside the signal handler
  (not async-signal-safe).
- `input.c:1213-1219` — on `ENODEV`/`EBADF`/`EIO`, `shell_input_drain_fd()` closes/reopens only
  the gamepad fd; reserved (home/vendor/volume) and touch fds are never reopened after udev
  recreates the node (s2idle).
- `input.c:389` — `shell_input_open_reserved_nodes()` resets `reserved_fd_count = 0` without
  closing previously opened fds (leak on re-init).
- `input.c:375-383` — the comment claims each node is opened "exactly once"; the code only
  excludes the gamepad and opens every other match.
- `screen_users.c:209-218` — `settings_set_profile(id)` validates and falls back to `default`
  (`settings.c:70,1026`), yet `s->profile_id` and `PLAYOS_PROFILE_ID` are set from raw `id`.

**Decisions locked:**
1. **Signal safety:** `handle_signal()` sets only `volatile sig_atomic_t` state (exit flag +
   signal number); the loop logs `received signal %d, exiting` and exits after observing it.
   `handle_screenshot_signal()` stays flag-only as today.
2. **fd recovery:** store the device path in `shell_reserved_fd`; on `ENODEV`/`EBADF`/`EIO`
   close and reopen at the existing 2 s rescan cadence; reserve-node discovery closes any
   previously opened reserved fds before resetting the count; the touch fd reopens by path when
   an error is seen.
3. **Node dedup:** one fd per unique device path (compare stored paths), matching the comment.
4. **Canonical profile id:** attempt `settings_set_profile(id)`, fall back to `"default"` on
   failure; then take the canonical id from `settings_profile_id()` (`src/settings.h:50`) for
   `s->profile_id` and `PLAYOS_PROFILE_ID` — never the raw `id`.

**Required repositories:** `playos-shell` (code + host tests); `playos-refdistro`
(`versions.lock` pin at close-out); `playos-memorymap` (module page/status at close-out).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S2-T1 | Async-signal-safe exit flag + post-loop log | `playos-shell` | done |
| P1-S2-T2 | Reopen reserved/touch fds on device error; close before re-init | `playos-shell` | done |
| P1-S2-T3 | Per-path reserved-node dedup (update comment to match) | `playos-shell` | done |
| P1-S2-T4 | Canonical profile id for `s->profile_id` + env | `playos-shell` | done |
| P1-S2-T5 | Host tests: profile-id canonicalisation + reserved-fd helper | `playos-shell` | done |
| P1-S2-T6 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | done |

**Acceptance criteria:**
- [x] No non-async-signal-safe call inside a signal handler.
- [x] Reserved and touch fds recover after device recreation (host test for the helper + resume
      evidence); re-running reserved discovery leaks no fd.
- [x] Reserved nodes are opened once per device path.
- [x] An invalid profile id can never reach `s->profile_id` or `PLAYOS_PROFILE_ID`; the
      canonical `default` is used (host-tested).
- [x] `ctest` 34/34, wiring green, zero new warnings.

**Test strategy:** host tests for the profile-id canonicalisation path and any extracted
reserved-fd table helper; grep/review confirms no logging in signal handlers; optional device
s2idle-resume evidence (volume/home/touch work after wake).

**Gotchas:** the Ally reserved buttons are momentary taps; s2idle resets the USB controller and
udev recreates evdev nodes (the gamepad `ENODEV` path is already proven on device); destroying
the virtual pad leaves the shell fd hung-up.

**Implementation (2027-01-01):**
- `playos-shell` `a2c092e`: signal handling — `g_exit_signal` (`volatile sig_atomic_t`);
  `handle_signal()` only stores the signal and the loop condition checks it; the
  `received signal %d, exiting` log runs after loop exit. `handle_screenshot_signal()`
  remains flag-only.
- New pure `src/fd_table.[ch]` (`shell_fd_entry`, `shell_fd_table_add/has_path/close_all`) and
  `struct shell_fd_entry reserved_fds[]` in shell state; `shell_input_open_reserved_nodes()`
  closes prior fds via `shell_fd_table_close_all()` before re-discovery and dedups by device
  path; `shell_input_drain_fd()` returns ENODEV/EBADF/EIO to the caller, which closes and
  marks the slot dead; `shell_input_retry_reserved()` reopens by stored path at the 2 s rescan
  cadence; `find_touch_device(path_out, …)` records `touch_path` and
  `shell_input_touch_retry()` reopens by path (fallback rediscovery) on the same cadence;
  `shell_wait_for_events()` poll array sized from `SHELL_FD_TABLE_MAX`.
- Profile: new `settings_canonical_profile_id()` (valid request → selected, invalid →
  `"default"`, returns `settings_profile_id()`); `users_sign_in()` uses it for `s->profile_id`,
  display fallback and `PLAYOS_PROFILE_ID` (no raw id reaches state/env).
- Tests: new `tests/test_fd_table.c` suite (add/dedup/full/close-all/reuse) and canonical-id
  checks in `tests/test_settings.c`; `ctest` **34/34**, `tools/check-screen-wiring.sh` OK
  (24 screens), build zero new warnings (only pre-existing `settings.c:850`).
- Close-out: `playos-refdistro/versions.lock` bumped (`c1d41f6`); `AGENTS.md`, this write-up
  and [`index.md`](index.md) updated.
- **Parked:** on-device s2idle-resume evidence for reserved/touch fd reopen (the path-table
  logic is host-tested; the fd-error branch is code-reviewed, not simulated on hardware in
  this pass).

---

## P1-S3 — Theme and shader correctness

**Goal:** make the accent preview match the rendered UI and fix shader edge-case faults.

**Primary outcome:** one effective-accent calculation feeds `shell_accent_rgb()`, XMB accent
tokens and Settings swatches; fixed accents drive the focus ring; the high-contrast lift applies
once; the gradient shader never divides by zero and falls back to solid on a missing uniform;
the SDF shader is released on its missing-uniform path.

**Covers:** A6–A7 · **Sequencing:** independent; P2-S3-T4's contrast review builds on it.
**Status:** placeholder — **implementation-ready (reviewed 2027-01-01)**; not scheduled.

**Evidence:**
- `shell_theme.c:177-196,326-330` — the high-contrast lift (`:182-186`, `*0.60+0.40`) is
  applied separately in `xmb_refresh_colors()` and `shell_accent_rgb()`; `:212-214` also makes
  `focus_r/g/b` come from the palette (`g_classic_active.focus_*` copies them), ignoring the
  accent.
- `screen_settings.c:2150-2166` — Appearance swatches call `shell_accent_rgb()` only for
  `auto` (`:2155-2156`); fixed accents draw raw `a->r/g/b` so high-contrast previews differ.
- `render_util.c:646,663-666` — gradient shader divides by `range.y - range.x` (can be ~0);
  `s_gradient_ready` set without validating uniform locations (`-1`).
- `render_util.c:167-201` — SDF init zeroes `id` on the missing-uniform path (`:192-199`)
  without `UnloadShader` (`:175-178` = compile-failure path).
- `tests/test_theme.c:126-137` — fixed-accent equality only checked under blue; high-contrast +
  fixed accent and focus-vs-accent untested.

**Decisions locked:**
1. **One effective-accent function.** Static `theme_accent_effective(palette_idx, accent_idx,
   slot, &r,&g,&b)` in `shell_theme.c`: fixed ignores slot; `auto` uses the per-slot table
   (+default); high-contrast then applies `c = c*0.60 + 0.40` once. `shell_accent_rgb()` and
   `xmb_refresh_colors()` call it; no other lift.
2. **Token mapping.** Fixed accent: `glow_cyan_* = wave_* = focus_* = effective`;
   `primary_* = effective*0.65 + 0.35`; classic `accent_* = XMB primary_*`, `focus_* = XMB
   focus_*`. `auto`: palette glow/wave/primary/focus untouched.
3. **Focus rule.** Fixed → `XMB_FOCUS_*`/classic focus = effective accent; `auto` → palette XMB
   focus (`shell_theme.c/.h` documented).
4. **Settings swatches.** Use `shell_accent_rgb(SHELL_THEME_SLOT_SETTINGS, …)` for every
   accent (drop raw `a->r/g/b`); palette cards keep `d->colors.accent_*`.
5. **Gradient guard.** New pure `src/render_math.[ch]`: `render_gradient_range_span(lo,hi)` =
   `max(hi-lo,1.0f)`; `render_uniforms_valid(locs,count)` = all ≥ 0 (count>0). Shader divides by
   `max(gradientRange.y - gradientRange.x, 1.0)`; `gradient_shader_init()` validates the three
   locations before `s_gradient_ready = true`, else logs + `UnloadShader()` + zero id (solid
   fallback); CPU sends `range[1] = gl_bottom + render_gradient_range_span(gl_bottom,gl_top)`.
6. **SDF cleanup.** Missing-uniform branch only: `UnloadShader(s_sdf_shader)` before `id = 0`;
   compile-failure branch unchanged and never unloads `rlGetShaderIdDefault()`; `s_sdf_ready`
   stays false.

**Required repositories:** `playos-shell` (code + host tests); `playos-refdistro`
(`versions.lock` pin at close-out); `playos-memorymap` (module page/status at close-out).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S3-T1 | `theme_accent_effective()` + token mapping (lift once) | `playos-shell` | not started |
| P1-S3-T2 | Focus rule, Settings swatches, palette×accent `test_theme` matrix | `playos-shell` | not started |
| P1-S3-T3 | `render_math.[ch]`, gradient guards, `test_render_math` | `playos-shell` | not started |
| P1-S3-T4 | `UnloadShader` on SDF/gradient invalid-uniform paths | `playos-shell` | not started |
| P1-S3-T5 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | not started |

**Acceptance criteria:**
- [ ] Every palette×fixed accent×valid slot: `shell_accent_rgb(slot)` == `XMB_GLOW_CYAN_*` ==
      `XMB_WAVE_*` == `XMB_FOCUS_*`; every palette×accent: `accent_* == XMB_PRIMARY_*`; under
      `auto`, palette glow/wave/primary/focus are accent-independent (host-tested).
- [ ] Lift exactly once: high-contrast + fixed accent → `descriptor*0.60+0.40`; auto slots
      likewise (host-tested).
- [ ] Focus rule holds for every palette×accent; Settings swatches use `shell_accent_rgb()`
      (host test + session/device screenshot evidence).
- [ ] Gradient helpers unit-tested; missing uniforms → solid fallback + shader released;
      SDF released on its missing-uniform path (owned shader only, `s_sdf_ready` false).
- [ ] `ctest` 35/35 (34 + `render_math`), `check-screen-wiring.sh` green, zero new warnings.

**Test strategy:** extend `tests/test_theme.c` with a palette×accent loop using descriptor ids
and `near()`, asserting the per-slot rules, lift arithmetic and `auto` token stability; reset to
`blue`/`auto` afterwards. New `tests/test_render_math.c`: span zero/negative/<1px clamps to 1,
normal span returns the difference; `render_uniforms_valid` rejects any `-1`, accepts all ≥0,
rejects 0/NULL. Shader failures: review + logs + session smoke; Settings → Appearance
screenshots (high-contrast fixed accent; blue + teal).

**Gotchas:** host ctest has no GL; keep logic in pure helpers; never `UnloadShader()` the
default shader; classic focus copies `XMB_FOCUS_*` (fix in `xmb_refresh_colors()`); keep the
blue fixed-accent assertion valid; `SHELL_THEME_SLOT_*` = 5 slots + default.

---

## P1-S4 — Dead-code and hint-plumbing cleanup

**Goal:** remove dead production-unreferenced code and settle the key-hint UX in one direction
(delete the no-op plumbing, as bottom hint bars were deliberately retired in S79/S80).

**Primary outcome:** no production-unreferenced reset/hud/hint function remains; the five dead
reset hooks are wired at their real production point or deleted with tests/docs updated; the
hint decision is applied at every call site; `docs/stitch-screen-contract.md` matches the code.

**Covers:** A8, B1 · **Sequencing:** no dependency; P1-S7-T4 re-checks the contract; P2-S6-T1
tokenizes the surviving metrics. **Status:** placeholder — not scheduled.

**Evidence:**
- Dead reset hooks: `shell_home_state_reset`, `shell_library_view_state_reset`,
  `shell_time_state_reset`, `shell_media_state_reset`, `shell_profile_state_reset`
  (`shell_screen_state.c:13,20,99,106,113`) have no production caller: the first three are
  referenced only by `tests/test_shell_state.c`, and `shell_media_state_reset` /
  `shell_profile_state_reset` have no caller at all. Screens reset inline:
  `screen_home.c:349-388`, `screen_library_view.c:48-57`, `screen_time.c:123-132`,
  `screen_media.c:419-428`, `screen_profile.c:102-114`.
- Dead `hud_model_build` (`hud_model.c:70`, `hud_model.h:68`): only `tests/test_hud_model.c`
  calls it; `hud_perf_name()` is the real caller-facing helper (`shell_bar.c:136`).
- Hint no-ops: `ui_hint_bar_draw` / `ui_hint_row_draw` (`ui_chrome.c:109-125`) draw nothing yet
  are called from `screen_installer.c` (7), `screen_gallery.c` (5), `screen_recovery.c` (4),
  `screen_time.c` (3), `screen_storage.c` (1), `screen_game_detail.c` (1),
  `screen_about.c` (1). `xmb_draw_hint_row`/`xmb_draw_home_footer` (`xmb_ui.c:459-478`) are
  also no-ops. `docs/stitch-screen-contract.md:15` still lists an unused reset hook.

**Decisions locked:**
1. **Reset hooks:** wire `shell_library_view_state_reset()` at the top of
   `screen_library_view_enter()` (capture `pending_filter`, reset, re-apply `filter`, clear
   `pending_filter`; the P1-S1 `library_storage_refresh()` call stays after the reset so the
   cached storage line is refilled); wire `shell_time_state_reset()` at the top of
   `screen_time_enter()` (replace inline resets; keep `sel = TIME_ROW_SYNC` + zone); call
   `shell_home_state_reset()` from the profile sign-in/switch path (`users_sign_in()`, after
   `settings_load(s)` inside the canonical-id block added by P1-S2), keeping the inline
   `initialized` guard for normal back-navigation. **Delete**
   `shell_media_state_reset()` and `shell_profile_state_reset()` (UI-only defaults guarded by
   `initialized`), removing their test/contract references.
2. **hud_model:** keep `hud_perf_name()`; delete `hud_model_build()`, the
   `hud_slot`/`hud_input`/`hud_model` types and `hud_thermal_name()` if no caller remains; trim
   `tests/test_hud_model.c` and the test CMake source list to the kept helpers.
3. **Hints:** delete the no-op plumbing and every hint array/call site in the seven screens
   (`ui_hint_bar_draw`, `ui_hint_row_draw`, `xmb_draw_hint_row`, `xmb_draw_home_footer`, the
   `struct ui_hint`/`xmb_hint_item` arrays and unused `xmb_layout` helpers); keep
   `xmb_layout` only if still referenced, otherwise delete with its test.
4. **Docs/tests:** update `docs/stitch-screen-contract.md` (reset column, remove hint/dead
   names) and `tests/test_shell_state.c` + `test_hud_model.c` to test only live code.

**Required repositories:** `playos-shell` (code + tests + `docs/stitch-screen-contract.md`);
`playos-memorymap` (module pages at close-out); `playos-refdistro` (`versions.lock` pin at
close-out).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S4-T1 | Wire library/time/home reset hooks; delete media/profile hooks | `playos-shell` | not started |
| P1-S4-T2 | Delete dead `hud_model_build` (+ types/helper) and trim its test | `playos-shell` | not started |
| P1-S4-T3 | Delete hint no-ops, hint arrays and all call sites | `playos-shell` | not started |
| P1-S4-T4 | Sync `docs/stitch-screen-contract.md`, state tests, CMake test sources | `playos-shell` | not started |
| P1-S4-T5 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | not started |

**Acceptance criteria:**
- [ ] No production-unreferenced reset/hud/hint function remains, or each is wired and called.
- [ ] `docs/stitch-screen-contract.md` matches the code's reset mechanism.
- [ ] The hint decision is applied at all listed call sites; no screen builds hint arrays that
      never render.
- [ ] `ctest` 34/34 (or the updated suite count), wiring green, zero warnings.

**Test strategy:** `rg` audit shows removed symbols absent from `src/` and `tests/`; `ctest`
passes after the test trims; `check-screen-wiring.sh` green; screenshot pass on the affected
screens (installer/recovery/gallery/time/storage/game_detail/about) confirms no visual
regression from removing invisible hint arrays.

**Gotchas:** Home preserves `tile`/`focus`/`nav` across back-navigation — do not reset on enter;
`docs/stitch-screen-contract.md` is used by `RECIPES/18-stitch-to-shell.md`.

---

## P1-S5 — Confirm and toast consistency

**Goal:** one destructive-confirm gesture policy and one toast system across the shell.

**Primary outcome:** one `shell_hold_confirm` model drives every destructive confirm with one
documented rule (hold duration per action); gallery and users emit toasts through
`shell_toast_push`/`shell_set_toast` with no duplicate message renderers.

**Covers:** B2–B3 · **Sequencing:** independent; P2-S1-T2 reuses the model and adds the shared
gauge renderer. **Status:** placeholder — not scheduled.

**Evidence:**
- Hold-confirm duplication: installer `INSTALLER_HOLD_SECONDS 3.0` (`screen_installer.c:31`,
  logic `:130-194`); recovery 1.5 s hold (`screen_recovery.c:359-385`); power reboot/power-off
  confirms on a single A press (`screen_system.c:420-436`); gallery delete confirms on tap A
  (`screen_gallery.c:775-787`).
- Two local toast systems duplicate the shared one: `screen_gallery.c:60-64` (`show_message`
  writing `gallery.message`/`message_until`, drawn `:980-994`) and `screen_users.c:134-138`
  (`show_message` writing `users.message`/`message_until`), alongside `shell_toast_push`/
  `shell_set_toast` (`main.c:829-843`).

**Decisions locked:**
1. **Confirm policy:** every destructive/irreversible action uses hold-to-confirm via
   `shell_hold_confirm`; default hold 1.5 s, installer disk erase 3.0 s; no tap-confirm
   exceptions. Applies to installer start, recovery rollback/factory reset, power
   reboot/power-off, gallery delete.
2. **Model API:** `shell_hold_confirm` (state + `begin(now)`, `update(now, held)`,
   `progress(now)`, `fired`, `cancel()`), pure C with no raylib/IPC, unit-tested.
3. **One toast:** switch gallery/users `show_message` callers to `shell_toast_push`/
   `shell_set_toast`; remove `gallery.message*` / `users.message*` fields and draw code.

**Required repositories:** `playos-shell` (code + host tests); `playos-refdistro`
(`versions.lock` pin at close-out); `playos-memorymap` (module page/status at close-out).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S5-T1 | `shell_hold_confirm` pure model + `test_hold_confirm` suite | `playos-shell` | not started |
| P1-S5-T2 | Adopt the model in installer + recovery (keep 3.0 / 1.5 s durations) | `playos-shell` | not started |
| P1-S5-T3 | Convert power reboot/off + gallery delete to shared hold confirm | `playos-shell` | not started |
| P1-S5-T4 | Migrate gallery/users `show_message` to shared toast; delete local fields | `playos-shell` | not started |
| P1-S5-T5 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | not started |

**Acceptance criteria:**
- [ ] One hold-confirm implementation drives every destructive confirm, with an action→duration
      table recorded in the sprint result; no tap-confirm remains for destructive actions.
- [ ] Gallery and Users use the shared toast; no duplicate message rendering paths remain.
- [ ] Host test covers confirm progress/fire/cancel.
- [ ] `ctest` 34/34, wiring green, zero warnings.

**Test strategy:** new `tests/test_hold_confirm.c` (progress 0/half/full, fire at threshold,
cancel on release, re-arm after cancel); updated state tests; session/device screenshots of the
power confirm, gallery delete modal and installer confirm.

**Gotchas:** the installer must ignore a button already held across the card transition
(`INSTALL_CARD_HOLD_OFF` pattern); power reboot/shutdown call trusted IPC and are human-only;
the system confirm modal is shared with settings.

---

## P1-S6 — CI and CMake test ergonomics

**Goal:** put build/test guard-rails into automation and make adding a test one correct step.

**Primary outcome:** a `.github` workflow builds and runs all tests plus the wiring check on
every push/PR; adding a host test is one `add_shell_test()` call that always compiles with
`-UNDEBUG`; the `-Werror` and sanitizer policy is recorded and enforced or explicitly parked.

**Covers:** D1–D2 · **Sequencing:** no dependency; gates P3-S1-T6 (new suites use the helper)
and P3-S2-T4 (harness wired into CI). **Status:** placeholder — not scheduled.

**Evidence:**
- No `.github/` in `playos-shell`; `CONTRIBUTING.md` claims `-Werror` in CI and "all CI layers
  1–5 must pass before merge".
- `CMakeLists.txt:335-337` — flags are `-Wall -Wextra -Wno-unused-parameter`; no `-Werror`, no
  sanitizer option.
- Test registration repeats source lists per test (`CMakeLists.txt:357-697`, 34 `add_test()`
  entries; e.g. `test_theme` enumerates `src/settings.c src/gallery_scan.c src/screen_gallery.c
  …`).
- `CMakeLists.txt:701-705` — the `-UNDEBUG` loop hardcodes 28 of the 34 test names (it
  already includes `test_shell_probe` from P1-S1 and `test_fd_table` from P1-S2), so the other
  six (`test_downloads`, `test_screen_wiring`, `test_shell_paths`, `test_store_icons`,
  `test_store_model`, `test_transition`) silently skip the assert-enabled rebuild.
- `screen_wiring` test (`CMakeLists.txt:587`) runs `tools/check-screen-wiring.sh`.

**Decisions locked:**
1. **CI workflow:** add `.github/workflows/shell-verify.yml` on push/pull_request: one blocking
   job configuring `-DBUILD_TESTS=ON`, building, running `ctest --output-on-failure` and
   `bash tools/check-screen-wiring.sh`. Add `PLAYOS_WERROR=ON` and `PLAYOS_SANITIZE=ON`
   (ASan+UBSan) jobs — blocking if green in the PR, otherwise parked with an explicit
   follow-up note. Update `CONTRIBUTING.md` to state exactly what runs.
2. **CMake helper:** one `add_shell_test(name sources...)` owning executable, include dirs,
   `_POSIX_C_SOURCE`/`_DEFAULT_SOURCE` where needed, `-Wall -Wextra -UNDEBUG` (plus
   `-Werror` when `PLAYOS_WERROR=ON`) and `add_test`; migrate all 34 tests and delete the
   hardcoded `foreach`.
3. **Assert-guard verification:** `tools/check-test-flags.sh` asserts every `test_*` target
   carries `-UNDEBUG` (via `compile_commands.json` or CMake target properties) and runs in CI.
4. **Dependencies in CI:** the workflow provides the `libplayos`/trusted-IPC headers
   (`playos-platform-api`/`playos-runtime` sibling or install prefix per
   [`index.md`](index.md) build notes); document the step in `CONTRIBUTING.md`.

**Required repositories:** `playos-shell` (CMake, tests, `.github`, `CONTRIBUTING.md`); no
`playos-refdistro` code change (pin not affected by CI-only work); `playos-memorymap` (status at
close-out).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S6-T1 | `.github/workflows/shell-verify.yml` (build + ctest + wiring guard) | `playos-shell` | not started |
| P1-S6-T2 | `add_shell_test()` helper; migrate all 34 tests; delete hardcoded loop | `playos-shell` | not started |
| P1-S6-T3 | `tools/check-test-flags.sh` and CI step verifying `-UNDEBUG` | `playos-shell` | not started |
| P1-S6-T4 | `PLAYOS_WERROR`/`PLAYOS_SANITIZE` options + `CONTRIBUTING.md` truth pass | `playos-shell` | not started |
| P1-S6-T5 | Close-out: evidence, docs/status | `playos-memorymap` | not started |

**Acceptance criteria:**
- [ ] CI runs configure → build → ctest → wiring check on push/PR and is green on current HEAD.
- [ ] `-Werror` job exists or `CONTRIBUTING.md` no longer claims it.
- [ ] Adding a host test = one `add_shell_test()` call; `-UNDEBUG` applies automatically to all
      registered tests (verified by the check script).
- [ ] `ctest` 34/34 passes locally and in CI.

**Test strategy:** local `ctest` 34/34 and `tools/check-test-flags.sh`; the CI run on the PR is
the acceptance evidence; verify a deliberately failing assert is caught (add a temporary probe
test under the helper, confirm failure, remove it).

**Gotchas:** `-UNDEBUG` exists because Release adds `-DNDEBUG` making asserts vacuous (S49);
some tests need extra include dirs (`external/raylib/src`, `PLAYOS_INCLUDE_DIR`) — the helper
must accept them; `screen_wiring` runs a bash script; `-Wno-unused-parameter` is currently
needed by shell code (P2-S6 revisits it).

---

## P1-S7 — Documentation truth pass

**Goal:** make every doc claim about the shell (screens, suites, paths, metadata rule) match the
tree, and resolve the runtime-metadata-read contract conflict.

**Primary outcome:** README, AGENTS and the shell memory-map claims about screens, test counts
and runtime metadata reads match the tree and the spec; no stale screen list, broken spec URL or
contradictory rule remains.

**Covers:** D4 · **Sequencing:** last in Phase 1 — run after P1-S4 (contract reset column) and
P1-S6 (final suite count/helper) so counts are written once. **Status:** placeholder — not
scheduled.

**Evidence:**
- `README.md` still lists 5 screens (`README.md:20-26`: Library default, Launching, System
  Update…) and "Start opens settings", and points its spec link at
  `playos-spec/playos-shell-spec.md` (`:48`), not `playos-spec/src/playos-shell-spec.md`; the
  shell has 24 enum screens.
- After P1-S1/P1-S2 the shell `AGENTS.md` counts are already current: `AGENTS.md:6` says
  `ctest 34/34` and `:210` says "34 suites" (actual 34 `add_test()`; the list contains
  `shell_probe` and `fd_table`); verify at edit time.
- `playos-memorymap/MODULES/shell/index.md:24` says "122 C/header files, ~38.4k lines …, 28
  host test suites" (actual 141 files, ~41.8k lines, 34 suites) and `:97` says "23-screen
  wiring guard" (the guard reports 24); `devquality.md:20,21,32` says "28 host suites" /
  "21 suites" — actual 34.
- `AGENTS.md:360`: "Do not read from the filesystem for game metadata at runtime…" contradicts
  `playos-spec/src/playos-shell-spec.md:167-180` (Game Discovery mandates scanning
  `playos_storage_get_games_root()` for `manifest.json`) and the code (`screen_library.c:313`,
  `library_live.c`).
- Stale references in `docs/stitch-screen-contract.md` are synced in P1-S4.

**Decisions locked:**
1. **README:** rewrite Screens/Navigation to the current map and point to
   `playos-shell/AGENTS.md` + `playos-memorymap/MODULES/shell/index.md` for detail; fix the spec
   URL to `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/playos-shell-spec.md`;
   document `-DBUILD_TESTS=ON` build/test commands.
2. **Metadata rule:** the shell spec's Game Discovery is authoritative — the shell scans
   `playos_storage_get_games_root()` for `/data/games/<id>/manifest.json` on startup/refresh.
   Rewrite the AGENTS "What NOT to Do" bullet to state that allowed path; no spec change.
3. **Counts:** derive at edit time (`ctest --test-dir build -N` = 34;
   `tools/check-screen-wiring.sh` = 24). AGENTS counts were already corrected to 34 by P1-S1/P1-S2
   (verify); update `MODULES/shell/index.md`, `devquality.md` (suite/file/line counts and the
   23→24 wiring note), and refresh their `last-verified`.
4. **Scope:** docs-only; no code change.

**Required repositories:** `playos-shell` (`README.md`, `AGENTS.md`); `playos-memorymap`
(`MODULES/shell/index.md`, `devquality.md`); `playos-spec` only if the spec itself needs the
wording clarified (not expected).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S7-T1 | Rewrite README screen/navigation + spec URL + build/test section | `playos-shell` | not started |
| P1-S7-T2 | Rewrite the AGENTS metadata-read bullet (counts already 34 from P1-S1/P1-S2) | `playos-shell` | not started |
| P1-S7-T3 | Refresh memory-map shell counts and `last-verified` | `playos-memorymap` | not started |
| P1-S7-T4 | Cross-check stitch contract + wiring script counts + `check-map.sh` | `playos-memorymap` | not started |
| P1-S7-T5 | Close-out: evidence, docs/status | `playos-memorymap` | not started |

**Acceptance criteria:**
- [ ] Every claim about screens/tests/paths in README, AGENTS and the shell memory-map matches
      `ctest`/`rg`/`wc` output.
- [ ] The metadata-read rule is stated once and consistently across AGENTS, memory-map and the
      shell spec.
- [ ] `tools/check-screen-wiring.sh` passes and reports the documented screen count;
      `check-map.sh` reports no new failures.
- [ ] No broken relative links in README/AGENTS/docs.

**Test strategy:** documentation checks only — `ctest -N` vs documented suite count,
`tools/check-screen-wiring.sh` vs documented screen count, `tools/check-map.sh` + `mdbook build`
for the map/spec, link scan of README/AGENTS.

**Gotchas:** precedence is spec > `versions.lock` > code > memory map; several repo-local
AGENTS status headers are known stale (the memory-map module pages win on state); `check-map.sh`
has pre-existing `STATUS.md`/`08-gotchas.md` token-cap failures unrelated to this pass.
