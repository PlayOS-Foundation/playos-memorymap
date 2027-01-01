# playos-shell — Phase 1 sprint write-ups

> **scope** implementation-ready write-ups for the seven Phase 1 (Wave 1) sprints of the shell maturity plan ·
> **last-verified** 2027-01-01 (implementation-readiness review) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~10k tokens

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
- [x] `ctest` 35/35 (new `shell_probe` suite), `check-screen-wiring.sh` green, zero new
      warnings.

**Test strategy:** host tests for extracted pure helpers (size/text formatting, recovery-tail
cache); session/device run with `PLAYOS_DEBUG_SCREEN=recovery|library|system|installer` opening
each screen, confirming no stall, idle stays ~1 fps (PERF scene) and capturing screenshots/logs;
full `ctest` + wiring guard.

**Implementation (2027-01-01):** `playos-shell` `ff7aaa6`: new `src/shell_probe.[ch]`
(one-shot pthread probe), `src/shell_probes.c` (update-bundle/install-payload/installer-disk
jobs, tick, busy, shutdown), `src/io_util.[ch]` (pure tail parse/free-space/bundle-version);
recovery log loaded once, Library/Settings storage cached 5 s, System `scanning`/`checking`,
Installer "Scanning disks...", main inits/ticks/shuts down probes and marks busy while pending,
offline `no_network` defers to scan completion. Tests: `tests/test_shell_probe.c`; `ctest`
33/33 then (35 since), wiring OK, zero new warnings; audit shows no
fopen/statvfs/mount/opendir in draw paths (exceptions in [`index.md`](index.md)). Close-out:
pin `a6931c9`. **Parked:** session/device smoke and on-Ally scan timing.

**Out of scope / risk:** installer/update redesign; trusted IPC changes; general thread
framework; risk: probe races (generation counter mandatory).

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
- [x] `ctest` 35/35, wiring green, zero new warnings.

**Test strategy:** host tests for the profile-id canonicalisation path and any extracted
reserved-fd table helper; grep/review confirms no logging in signal handlers; optional device
s2idle-resume evidence (volume/home/touch work after wake).

**Gotchas:** the Ally reserved buttons are momentary taps; s2idle resets the USB controller and
udev recreates evdev nodes (the gamepad `ENODEV` path is already proven on device); destroying
the virtual pad leaves the shell fd hung-up.


**Implementation (2027-01-01):** `playos-shell` `a2c092e`: `g_exit_signal` flag-only
`handle_signal` (log after loop exit); `src/fd_table.[ch]` path-keyed reserved-fd table used by
`reserved_fds`; reserved discovery closes prior fds + dedups by path; drain reports
ENODEV/EBADF/EIO, poll retries reserved nodes by stored path and touch by path/rediscovery at
the 2 s cadence (`find_touch_device()` records `touch_path`). Profile:
`settings_canonical_profile_id()` (invalid → `"default"`, returns `settings_profile_id()`)
used by `users_sign_in()` for state/env. Tests: `tests/test_fd_table.c` + canonical-id checks
in `tests/test_settings.c`; `ctest` 34/34 then (35 since). Close-out: pin `c1d41f6`.
**Parked:** on-device s2idle-resume reconnect evidence.
---

## P1-S3 — Theme and shader correctness

**Goal:** make the accent preview match the rendered UI and fix shader edge-case faults.

**Primary outcome:** one effective-accent calculation feeds `shell_accent_rgb()`, XMB accent
tokens and Settings swatches; fixed accents drive the focus ring; the high-contrast lift applies
once; the gradient shader never divides by zero and falls back to solid on a missing uniform;
the SDF shader is released on its missing-uniform path.

**Covers:** A6–A7 · **Sequencing:** independent; P2-S3-T4's contrast review builds on it.
**Status:** **implemented 2027-01-01** — `playos-shell` `13d8755`, `playos-refdistro` pin
`7c6fb37`; tasks P1-S3-T1..T5 done. Evidence below.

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
| P1-S3-T1 | `theme_accent_effective()` + token mapping (lift once) | `playos-shell` | done |
| P1-S3-T2 | Focus rule, Settings swatches, palette×accent `test_theme` matrix | `playos-shell` | done |
| P1-S3-T3 | `render_math.[ch]`, gradient guards, `test_render_math` | `playos-shell` | done |
| P1-S3-T4 | `UnloadShader` on SDF/gradient invalid-uniform paths | `playos-shell` | done |
| P1-S3-T5 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | done |

**Acceptance criteria:**
- [x] Every palette×fixed accent×valid slot: `shell_accent_rgb(slot)` == `XMB_GLOW_CYAN_*` ==
      `XMB_WAVE_*` == `XMB_FOCUS_*`; every palette×accent: `accent_* == XMB_PRIMARY_*`; under
      `auto`, palette glow/wave/primary/focus are accent-independent (host-tested).
- [ ] Lift exactly once: high-contrast + fixed accent → `descriptor*0.60+0.40`; auto slots
      likewise (host-tested).
- [x] Focus rule holds for every palette×accent; Settings swatches use `shell_accent_rgb()`
      (host test done; session/device screenshot evidence parked — see Implementation).
- [x] Gradient helpers unit-tested; missing uniforms → solid fallback + shader released;
      SDF released on its missing-uniform path (owned shader only, `s_sdf_ready` false).
- [x] `ctest` 35/35 (34 + `render_math`), `check-screen-wiring.sh` green, zero new warnings.

**Test strategy:** extend `tests/test_theme.c` with a palette×accent loop using descriptor ids
and `near()`, asserting the per-slot rules, lift arithmetic and `auto` token stability; reset to
`blue`/`auto` afterwards. New `tests/test_render_math.c`: span zero/negative/<1px clamps to 1,
normal span returns the difference; `render_uniforms_valid` rejects any `-1`, accepts all ≥0,
rejects 0/NULL. Shader failures: review + logs + session smoke; Settings → Appearance
screenshots (high-contrast fixed accent; blue + teal).

**Gotchas:** host ctest has no GL; keep logic in pure helpers; never `UnloadShader()` the
default shader; classic focus copies `XMB_FOCUS_*` (fix in `xmb_refresh_colors()`); keep the
blue fixed-accent assertion valid; `SHELL_THEME_SLOT_*` = 5 slots + default.

**Implementation (2027-01-01):** `playos-shell` `13d8755`: `shell_theme.c` adds
`theme_accent_effective()`; fixed accent sets glow/wave/focus to it and primary to the
0.65/0.35 mix, auto keeps palette tokens/focus; `shell_accent_rgb()` delegates (rule in
`shell_theme.h`); Settings swatches call `shell_accent_rgb()` for every accent. New pure
`src/render_math.[ch]`; gradient shader clamps `max(span,1.0)`, init validates uniforms and
unloads the owned shader on failure, CPU range uses the guarded span; SDF missing-uniform
branch unloads the owned shader before zeroing id. Tests: `test_theme` palette×accent matrix
+ `test_render_math`; `ctest` 35/35, wiring OK, zero new warnings. Close-out: pin `7c6fb37`.
**Parked:** Settings screenshots + shader-failure smoke.
---

## P1-S4 — Dead-code and hint-plumbing cleanup

**Goal:** remove dead production-unreferenced code and delete the no-op key-hint plumbing
(bottom hint bars/footers were retired in S79/S80).

**Primary outcome:** no production-unreferenced reset/hud/hint function remains; dead reset
hooks are wired at production points or deleted with tests/docs updated; `hud_model` exports
only `hud_perf_name()`; the no-op hint surface (34 calls, 11 screens, types, footer helpers,
`xmb_layout`) is gone; `docs/stitch-screen-contract.md` matches the code.

**Covers:** A8, B1 · **Sequencing:** independent; P1-S7-T4 re-checks the contract; P2-S6-T1
tokenizes surviving metrics. **Status:** placeholder — **implementation-ready (reviewed
2027-01-01)**; not scheduled.

**Evidence:**
- Dead reset hooks (`shell_screen_state.c:13,20,99,106,113`): `shell_home_state_reset`,
  `shell_library_view_state_reset`, `shell_time_state_reset` are test-only
  (`tests/test_shell_state.c`); `shell_media_state_reset`/`shell_profile_state_reset` have no
  caller. Inline resets: `screen_home.c:349-391`, `screen_library_view.c:48-57`,
  `screen_time.c:123-132`, `screen_media.c:419-428`, `screen_profile.c:102-114`.
- Dead `hud_model`: `hud_model_build()` (`hud_model.c:70`, `.h:68`), `hud_thermal_name()` and
  the `hud_slot`/`hud_input`/`hud_model` types are test-only (`tests/test_hud_model.c`);
  `hud_perf_name()` is live (`shell_bar.c:136`). Unused `hud_model.h` include at
  `screen_home.c:21`; `main.c:468` comment names the retired HUD model.
- `ui_hint_*` no-ops (`ui_chrome.c:109-125`, `struct ui_hint` `ui_chrome.h:14`): 22 calls —
  installer 7, gallery 5, recovery 4, time 3, storage 1, game_detail 1, about 1.
- `xmb_draw_hint_row` (`xmb_ui.c:459-466`, `struct xmb_hint_item` `xmb_ui.h:44`): 12 calls —
  network_view 8, settings 2, system_view 1, developer 1; `xmb_draw_home_footer`
  (`xmb_ui.c:469-477`) has zero callers.
- Dead footer code: `xmb_footer_badge_text_width`, `xmb_footer_measure_*`,
  `xmb_draw_footer_item` (`xmb_ui.c:182-`, `xmb_ui.h:36-86`), `src/xmb_layout.[ch]` and
  `tests/test_xmb_layout.c` — only the retired hint/footer code uses them.
- Docs drift: `docs/stitch-screen-contract.md:67,89,144` describe hint no-ops (`:15` names
  `shell_library_view_state_reset`); `AGENTS.md` (`:57-58,155-159,165-168,186,219`) and
  memory-map `index.md`/`architecture.md` mention `xmb_layout`/HUD model/hints.

**Decisions locked:**
1. **Reset hooks.** In `screen_library_view_enter()`: capture `pending_filter`,
   `shell_library_view_state_reset(&s->library_view)`, re-apply `filter`, clear
   `pending_filter`, `screen_library_load(s,false)`, **`library_live_rebuild(s)`**
   (`library_live.h:13`; `screen_library_load(s,false)` early-returns once `library_scanned`
   at `screen_library.c:291` while reset memsets `live_entries`/`live_sizes`), then
   `library_storage_refresh(s)` (P1-S1 cache refill). In `screen_time_enter()`:
   `shell_time_state_reset(&s->time)`, then `sel = TIME_ROW_SYNC`, copy
   `settings_time_zone()` into `zone`, `time_refresh(s)`. Call `shell_home_state_reset(&s->home)`
   in `users_sign_in()` right after `settings_load(s)` (`screen_users.c:219`; all sign-in
   paths route through it), keeping `screen_home_enter()`'s `initialized` guard for
   back-navigation. Delete `shell_media_state_reset()`/`shell_profile_state_reset()`
   (definitions + `shell_screen_state.h` prototypes).
2. **hud_model trim.** Keep `hud_perf_name()`; delete `hud_model_build()`,
   `hud_thermal_name()`, `push_slot`/`format_network` and the
   `hud_slot`/`hud_slot_id`/`hud_hide_bits`/`hud_input`/`hud_model` types; drop the unused
   `hud_model.h` include in `screen_home.c`; fix `main.c:468`. Rewrite `tests/test_hud_model.c`
   for `hud_perf_name()` (Power Save/Performance/Balanced + unknown default); keep the suite.
3. **Hint removal (delete).** Delete `ui_hint_bar_draw`/`ui_hint_row_draw` + `struct ui_hint`;
   `xmb_draw_hint_row`/`xmb_draw_home_footer`/`xmb_draw_footer_item`/`xmb_footer_measure_*`/
   `xmb_footer_badge_text_width` + `struct xmb_hint_item`/`struct xmb_footer_item_cfg`; all 34
   call sites/hint arrays in the 11 screens; `src/xmb_layout.[ch]` + `tests/test_xmb_layout.c`
   + their CMake entries.
4. **Docs/tests sync.** Stitch contract (reset column; hint/footer mentions `:67,89,144`),
   `AGENTS.md` (layout, Visual system, host tests, HUD wording, counts), memory-map
   `index.md` + `architecture.md`, `tests/test_shell_state.c`, CMake (`SHELL_SOURCES` minus
   `xmb_layout.c`; drop `test_xmb_layout` target + `-UNDEBUG` entry). Result: **34/34** (35 − 1).

**Required repositories:** `playos-shell` (code + tests + `AGENTS.md` +
`docs/stitch-screen-contract.md`); `playos-memorymap` (module pages); `playos-refdistro`
(`versions.lock` pin).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S4-T1 | Wire library (+`library_live_rebuild`)/time/home resets; delete media/profile hooks | `playos-shell` | not started |
| P1-S4-T2 | Trim `hud_model` to `hud_perf_name`; fix include/comment; rewrite `test_hud_model` | `playos-shell` | not started |
| P1-S4-T3 | Delete hint no-ops, footer helpers, `xmb_layout`, all 34 call sites | `playos-shell` | not started |
| P1-S4-T4 | Sync stitch contract, AGENTS, memory-map, state tests, CMake lists | `playos-shell` | not started |
| P1-S4-T5 | Close-out: evidence, pin bump, docs/status (realign 35→34 in P1-S5..S7) | `playos-refdistro` | not started |

**Acceptance criteria:**
- [ ] No production-unreferenced reset/hud/hint function remains; `hud_model` exports only
      `hud_perf_name()`.
- [ ] Library reset runs at enter and the grid stays populated (`library_live_rebuild` after
      reset/load); Home resets on profile sign-in (inline guard keeps back-nav state); Time
      resets on enter; media/profile hooks gone.
- [ ] Stitch contract, `AGENTS.md` and module pages no longer mention hint no-ops/`xmb_layout`/
      retired HUD model; reset column matches code.
- [ ] All 34 hint call sites and the hint/footer/`xmb_layout` APIs are gone (`rg` clean).
- [ ] `ctest` 34/34 (`xmb_layout` suite removed from 35), wiring green, zero new warnings.

**Test strategy:** `rg` audit for removed symbols (`shell_media_state_reset`,
`shell_profile_state_reset`, `hud_model_build`, `hud_thermal_name`, `ui_hint_bar_draw`,
`ui_hint_row_draw`, `xmb_draw_hint_row`, `xmb_draw_home_footer`, `xmb_draw_footer_item`,
`xmb_footer_`, `xmb_layout`, `struct ui_hint`, `struct xmb_hint_item`) across `src/`,
`tests/`, `docs/`, `AGENTS.md`, memory-map; `ctest` 34/34; `check-screen-wiring.sh`; zero new
warnings; session/device smoke of Library (grid populated after enter), Time and a profile
switch (Home at defaults); hints were invisible so no visual diff.

**Gotchas:** `screen_library_load(s,false)` early-returns once `library_scanned` — call
`library_live_rebuild()` after reset or the grid is empty; never reset Home on enter;
`hud_thermal_name` has no caller outside `hud_model_build`; `xmb_footer_*`/`xmb_layout` become
orphaned with the hint/footer functions; the stitch contract is consumed by
`RECIPES/18-stitch-to-shell.md`.

---

## P1-S5 — Confirm and toast consistency

**Goal:** one destructive-confirm gesture policy and one toast system across the shell.

**Primary outcome:** one `shell_hold_confirm` model drives every destructive confirm with one
documented rule; gallery/users toasts use `shell_toast_push`/`shell_set_toast`.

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
  `shell_set_toast` (`main.c:829-841`).

**Decisions locked:**
1. **Confirm policy:** every destructive/irreversible action uses hold-to-confirm via
   `shell_hold_confirm`; default hold 1.5 s, installer disk erase 3.0 s; no tap-confirm
   exceptions. Applies to installer start, recovery rollback/factory reset, power
   reboot/power-off, gallery delete.
2. **Model API:** `shell_hold_confirm` (state + begin/update/progress/fired/cancel), pure C,
   unit-tested.
3. **One toast:** switch gallery/users `show_message` callers to `shell_toast_push`/
   `shell_set_toast`; remove `gallery.message*` / `users.message*` fields and draw code.

**Required repositories:** `playos-shell` (code + tests); `playos-refdistro` (pin);
`playos-memorymap` (module page).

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
- [ ] `ctest` 35/35, wiring green, zero warnings.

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
- `CMakeLists.txt:336-338` — flags are `-Wall -Wextra -Wno-unused-parameter`; no `-Werror`, no
  sanitizer option.
- Test registration repeats source lists per test (`CMakeLists.txt:358-707`, 35 `add_test()`
  entries; e.g. `test_theme` enumerates `src/settings.c src/gallery_scan.c src/screen_gallery.c
  …`).
- `CMakeLists.txt:711-715` — the `-UNDEBUG` loop hardcodes 29 of the 35 test names (it
  includes `test_shell_probe`/`test_fd_table`/`test_render_math` from P1-S1..S3), so the other
  six (`test_downloads`, `test_screen_wiring`, `test_shell_paths`, `test_store_icons`,
  `test_store_model`, `test_transition`) silently skip the assert-enabled rebuild.
- `screen_wiring` test (`CMakeLists.txt:588`) runs `tools/check-screen-wiring.sh`.

**Decisions locked:**
1. **CI workflow:** add `.github/workflows/shell-verify.yml` on push/pull_request: one blocking
   job configuring `-DBUILD_TESTS=ON`, building, running `ctest --output-on-failure` and
   `bash tools/check-screen-wiring.sh`. Add `PLAYOS_WERROR=ON` and `PLAYOS_SANITIZE=ON`
   (ASan+UBSan) jobs — blocking if green, else parked with a note. Update `CONTRIBUTING.md`
   to state exactly what runs.
2. **CMake helper:** one `add_shell_test(name sources...)` owning executable, include dirs,
   `_POSIX_C_SOURCE`/`_DEFAULT_SOURCE` where needed, `-Wall -Wextra -UNDEBUG` (plus
   `-Werror` when `PLAYOS_WERROR=ON`) and `add_test`; migrate all 35 tests and delete the
   hardcoded `foreach`.
3. **Assert-guard verification:** `tools/check-test-flags.sh` asserts every `test_*` target
   carries `-UNDEBUG` (via `compile_commands.json` or CMake target properties) and runs in CI.
4. **Dependencies in CI:** the workflow provides the `libplayos`/trusted-IPC headers
   (`playos-platform-api`/`playos-runtime` sibling or install prefix per
   [`index.md`](index.md) build notes); document the step in `CONTRIBUTING.md`.

**Required repositories:** `playos-shell` (CMake, tests, `.github`, `CONTRIBUTING.md`);
`playos-memorymap` (status); no `playos-refdistro` code change (CI-only).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S6-T1 | `.github/workflows/shell-verify.yml` (build + ctest + wiring guard) | `playos-shell` | not started |
| P1-S6-T2 | `add_shell_test()` helper; migrate all 35 tests; delete hardcoded loop | `playos-shell` | not started |
| P1-S6-T3 | `tools/check-test-flags.sh` and CI step verifying `-UNDEBUG` | `playos-shell` | not started |
| P1-S6-T4 | `PLAYOS_WERROR`/`PLAYOS_SANITIZE` options + `CONTRIBUTING.md` truth pass | `playos-shell` | not started |
| P1-S6-T5 | Close-out: evidence, docs/status | `playos-memorymap` | not started |

**Acceptance criteria:**
- [ ] CI runs configure → build → ctest → wiring check on push/PR and is green on current HEAD.
- [ ] `-Werror` job exists or `CONTRIBUTING.md` no longer claims it.
- [ ] Adding a host test = one `add_shell_test()` call; `-UNDEBUG` applies automatically to all
      registered tests (verified by the check script).
- [ ] `ctest` 35/35 passes locally and in CI.

**Test strategy:** local `ctest` 35/35 and `tools/check-test-flags.sh`; the CI run on the PR is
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
- `README.md` still lists 5 screens (`README.md:20-26`) and "Start opens settings", and links
  `playos-spec/playos-shell-spec.md` (`:48`) instead of `.../src/playos-shell-spec.md`; there
  are 24 enum screens.
- After P1-S1..S3 the shell `AGENTS.md` counts are already current: `AGENTS.md:6` says
  `ctest 35/35` and `:217` says "35 suites" (actual 35 `add_test()`; list contains
  `shell_probe`, `fd_table`, `render_math`); verify at edit time.
- `index.md:24` says "122 C/header files, ~38.4k lines …, 28 host test suites" (actual 143
  files, ~41.9k lines, 35 suites) and `:98` says "23-screen wiring guard" (guard reports 24);
  `devquality.md:20,21,32` says "28"/"21" suites — actual 35.
- `AGENTS.md:367`: "Do not read from the filesystem for game metadata at runtime…" contradicts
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
3. **Counts:** derive at edit time (`ctest --test-dir build -N` = 35;
   `tools/check-screen-wiring.sh` = 24). AGENTS counts were already corrected to 35 by P1-S1..S3
   (verify); update `MODULES/shell/index.md`, `devquality.md` (suite/file/line counts and the
   23→24 wiring note), and refresh their `last-verified`.
4. **Scope:** docs-only; no code change.

**Required repositories:** `playos-shell` (`README.md`, `AGENTS.md`); `playos-memorymap`
(`index.md`, `devquality.md`); `playos-spec` only if wording changes (not expected).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S7-T1 | Rewrite README screen/navigation + spec URL + build/test section | `playos-shell` | not started |
| P1-S7-T2 | Rewrite the AGENTS metadata-read bullet (counts already 35 from P1-S1..S3) | `playos-shell` | not started |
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
