# playos-shell — Phase 1 sprint write-ups

> **scope** implementation-ready write-ups for the seven Phase 1 (Wave 1) sprints of the shell maturity plan ·
> **last-verified** 2027-01-01 (P1-S5..S7 realigned after P1-S4) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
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
- `screen_recovery.c:237-278` — `recovery_draw_log_content()` reads up to 8 KB every drawn
  frame; `recovery_log_tail()` (`:82-145`) is never called.
- `screen_library_view.c:156-168,330` — `library_storage_text()` runs `statvfs` in `draw`;
  failure fabricates `"428 GB Free"` (`:166`).
- `screen_settings.c:333-354,378-410` `mount()`/`umount()`, `:243` `/data/updates` scan;
  `screen_installer.c:137-175,259` `/sys/block` scan on installer enter.
- Related (SHELL-05): `screen_storage.c:53-67` 1 Hz enter/poll query; `screen_library.c:405-438`
  recursive size walk per game.

**Decisions locked (implemented):**
1. **Recovery log:** load tail once on content open into shell state; draw renders cached
   lines; set `recovery_log_content = 1` only after success.
2. **Storage lines:** cache free-space text in `shell_library_view_state` + Settings hub; refresh
   on enter and ≤5 s; failure `"Storage unavailable"` (Library) / `"Storage overview"` (Settings).
3. **Async probes:** update-bundle, install-payload (incl. `mount()`) and installer disk scans
   are one-shot `shell_probe` pthread jobs (`shell_probe.c`/`shell_probes.c`) from the original
   triggers; results in `shell_probes_tick()` with a generation counter (stale replies dropped,
   incl. deferred offline check); UI shows `scanning`/`checking`/"Scanning disks...".
4. **Policy:** `*_draw()` does no file/device I/O; `*_enter()` may start a probe or bounded
   `stat`-class calls; exceptions in [`index.md`](index.md).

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

**Implementation (2027-01-01):** `playos-shell` `ff7aaa6`: `src/shell_probe.[ch]` one-shot
pthread probe, `src/shell_probes.c` jobs/tick/busy/shutdown, `src/io_util.[ch]` pure helpers;
recovery log loaded once, Library/Settings storage cached 5 s, System scanning/checking,
Installer "Scanning disks...", main ticks probes and marks busy, offline defers to scan. Tests:
`test_shell_probe`; `ctest` 33/33 then, wiring OK, zero new warnings; no blocking I/O in draw
paths (exceptions in [`index.md`](index.md)). Pin `a6931c9`. **Parked:** session/device smoke,
on-Ally scan timing.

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
- `main.c:389-396` — `handle_signal()` logs inside the handler (not async-signal-safe).
- `input.c:1213-1219` — `shell_input_drain_fd()` reopens only the gamepad on `ENODEV`/`EBADF`/
  `EIO`; reserved and touch fds never reopen after udev recreation (s2idle).
- `input.c:389,375-383` — reserved re-init resets `reserved_fd_count = 0` without closing
  prior fds; comment says "exactly once" but code opens every non-gamepad match.
- `screen_users.c:209-218` — `settings_set_profile(id)` falls back to `default`
  (`settings.c:70,1026`), yet `s->profile_id`/`PLAYOS_PROFILE_ID` use raw `id`.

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


**Implementation (2027-01-01):** `playos-shell` `a2c092e`: flag-only `handle_signal` (log after
loop); `src/fd_table.[ch]` path-keyed table for `reserved_fds` (close prior/dedup by path);
drain reports ENODEV/EBADF/EIO and poll retries reserved/touch nodes by path at 2 s
(`touch_path` recorded). `settings_canonical_profile_id()` (invalid → `"default"`) used by
`users_sign_in()` for state/env. Tests: `test_fd_table` + canonical-id checks in
`test_settings`; `ctest` 34/34 then. Pin `c1d41f6`. **Parked:** on-device s2idle resume.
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
- `shell_theme.c:177-196,326-330` — high-contrast lift (`*0.60+0.40`) duplicated in
  `xmb_refresh_colors()` and `shell_accent_rgb()`; `:212-214` feeds focus from the palette,
  ignoring the accent.
- `screen_settings.c:2150-2166` — Appearance swatches call `shell_accent_rgb()` only for
  `auto`; fixed accents draw raw `a->r/g/b`.
- `render_util.c:646,663-666` — gradient shader divides by `range.y - range.x` (~0) and
  `s_gradient_ready` ignores invalid (`-1`) uniforms.
- `render_util.c:167-201` — SDF missing-uniform path zeroes `id` without `UnloadShader`.
- `tests/test_theme.c:126-137` — fixed-accent only checked under blue.

**Decisions locked (implemented):**
1. **Effective accent:** static `theme_accent_effective(palette, accent, slot, &r,&g,&b)` in
   `shell_theme.c`: fixed ignores slot; `auto` uses the per-slot table (+default);
   high-contrast applies `c*0.60+0.40` once; `shell_accent_rgb()`/`xmb_refresh_colors()` call it.
2. **Tokens:** fixed accent sets `glow_cyan = wave = focus = effective` and `primary = effective
   *0.65 + 0.35`; `auto` keeps palette glow/wave/primary/focus; classic focus = XMB focus.
3. **Settings swatches** use `shell_accent_rgb(SHELL_THEME_SLOT_SETTINGS, …)` for every accent
   (palette cards keep `d->colors.accent_*`).
4. **Gradient guard:** `src/render_math.[ch]` with `render_gradient_range_span` =
   `max(hi-lo,1.0f)` and `render_uniforms_valid` (all ≥0, count>0); shader divides by
   `max(range.y-range.x,1.0)`; init validates locations before `s_gradient_ready`, else
   `UnloadShader()` + zero id; SDF missing-uniform path also unloads its owned shader.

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

**Implementation (2027-01-01):** `playos-shell` `13d8755`: `theme_accent_effective()` in
`shell_theme.c` (fixed accent sets glow/wave/focus + 0.65/0.35 primary, auto keeps palette);
`shell_accent_rgb()` delegates; Settings swatches use it. New `src/render_math.[ch]`; gradient
span clamped `max(span,1.0)`, uniforms validated, owned shader unloaded on failure; SDF path
also unloads before zeroing id. Tests: `test_theme` matrix + `test_render_math`; `ctest` 35/35,
wiring OK, zero new warnings. Pin `7c6fb37`. **Parked:** Settings screenshots, shader smoke.
---

## P1-S4 — Dead-code and hint-plumbing cleanup

**Goal:** remove dead production-unreferenced code and delete the no-op key-hint plumbing
(bottom hint bars/footers were retired in S79/S80).

**Primary outcome:** no production-unreferenced reset/hud/hint function remains; dead reset
hooks are wired at production points or deleted with tests/docs updated; `hud_model` exports
only `hud_perf_name()`; the no-op hint surface (34 calls, 11 screens, types, footer helpers,
`xmb_layout`) is gone; `docs/stitch-screen-contract.md` matches the code.

**Covers:** A8, B1 · **Sequencing:** independent; P1-S7-T4 re-checks the contract; P2-S6-T1
tokenizes surviving metrics. **Status:** implemented 2027-01-01 (`playos-shell` `561752e`, pin
`playos-refdistro` `b57b136`).

**Evidence (pre-fix):**
- Dead reset hooks (`shell_screen_state.c:13,20,99,106,113`): home/library_view/time hooks
  test-only, media/profile uncalled; screens reset inline.
- Test-only `hud_model_build()`/`hud_thermal_name()`/types (`hud_model.c:70`, `.h:68`) beside
  live `hud_perf_name()` (`shell_bar.c:136`); unused include `screen_home.c:21`; stale
  `main.c:468` comment.
- `ui_hint_*` no-ops: 22 calls (installer 7, gallery 5, recovery 4, time 3, storage 1,
  game_detail 1, about 1); `xmb_draw_hint_row`: 12 calls (network_view 8, settings 2,
  system_view 1, developer 1); `xmb_draw_home_footer` zero callers; footer helpers +
  `xmb_layout.[ch]` + `test_xmb_layout.c` only used by that code.
- Docs drift: `docs/stitch-screen-contract.md:67,89,144`, `AGENTS.md`
  (`:57-58,155-159,165-168,186,219`), memory-map `index.md`/`architecture.md`.

**Decisions locked:**
1. **Resets:** Library enter captures `pending_filter`, resets, re-applies filter, loads
   (`screen_library_load(false)`), `library_live_rebuild()`, `library_storage_refresh()`;
   Time resets then syncs row/zone/refresh; `users_sign_in()` resets Home after
   `settings_load()`; media/profile hooks called in `initialized` guards (wiring guard requires
   a hook per state struct).
2. **hud_model:** keep `hud_perf_name()` only; drop `screen_home.c` include; fix `main.c:468`;
   rewrite `tests/test_hud_model.c`; keep the suite.
3. **Hints:** delete `ui_hint_*`/`struct ui_hint`, `xmb_draw_hint_row`/`xmb_draw_home_footer`/
   `xmb_draw_footer_item`/footer helpers + structs, all 34 call sites, `xmb_layout.[ch]` +
   `tests/test_xmb_layout.c` + CMake entries.
4. **Docs/tests:** sync stitch contract, `AGENTS.md` (layout/visual/tests/HUD/counts),
   memory-map pages, CMake lists; result **34/34** (35 − 1).

**Required repositories:** `playos-shell` (code + tests + `AGENTS.md` +
`docs/stitch-screen-contract.md`); `playos-memorymap` (module pages); `playos-refdistro`
(`versions.lock` pin).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S4-T1 | Wire library (+`library_live_rebuild`)/time/home resets; wire media/profile hooks in guarded enters | `playos-shell` | done |
| P1-S4-T2 | Trim `hud_model` to `hud_perf_name`; fix include/comment; rewrite `test_hud_model` | `playos-shell` | done |
| P1-S4-T3 | Delete hint no-ops, footer helpers, `xmb_layout`, all 34 call sites | `playos-shell` | done |
| P1-S4-T4 | Sync stitch contract, AGENTS, memory-map, state tests, CMake lists | `playos-shell` | done |
| P1-S4-T5 | Close-out: evidence, pin bump, docs/status (realign 35→34 in P1-S5..S7) | `playos-refdistro` | done |

**Acceptance criteria:**
- [x] No production-unreferenced reset/hud/hint function remains; `hud_model` exports only
      `hud_perf_name()`.
- [x] Library reset runs at enter and the grid stays populated (`library_live_rebuild` after
      reset/load); Home resets on profile sign-in (inline guard keeps back-nav state); Time
      resets on enter; media/profile hooks wired at their guarded enters.
- [x] Stitch contract, `AGENTS.md` and module pages no longer mention hint no-ops/`xmb_layout`/
      retired HUD model; reset column matches code.
- [x] All 34 hint call sites and the hint/footer/`xmb_layout` APIs are gone (`rg` clean).
- [x] `ctest` 34/34 (`xmb_layout` suite removed from 35), wiring green, zero new warnings.

**Test strategy:** `rg` audit for removed symbols (`hud_model_build`, `hud_thermal_name`,
`ui_hint_*`, `xmb_draw_hint_row`/`home_footer`/`footer_item`, `xmb_footer_`, `xmb_layout`,
hint structs) across `src/`, `tests/`, `docs/`, `AGENTS.md`, memory-map; `ctest` 34/34; wiring
check; zero new warnings; session/device smoke of Library, Time, profile switch.

**Gotchas:** `screen_library_load(s,false)` early-returns once `library_scanned` — call
`library_live_rebuild()` after reset or the grid is empty; never reset Home on enter;
`hud_thermal_name` has no caller outside `hud_model_build`; `xmb_footer_*`/`xmb_layout` become
orphaned with the hint/footer functions; the stitch contract is consumed by
`RECIPES/18-stitch-to-shell.md`.

**Implementation (2027-01-01):** `playos-shell` `561752e`: resets wired in Library (pending
filter → reset → filter → `screen_library_load(false)` → `library_live_rebuild` → storage
refresh), Time, Home on sign-in; media/profile hooks called inside the existing `initialized`
guards (decision 1 adjusted: wiring guard requires a hook per state struct). `hud_model` keeps
only `hud_perf_name()`; `test_hud_model` rewritten; include/comment fixed. Deleted `ui_hint_*`,
`xmb_draw_hint_row`/`xmb_draw_home_footer`/footer helpers, hint/footer structs,
`xmb_layout.[ch]` + `test_xmb_layout` + CMake entries, all 34 hint call sites in 11 screens;
AGENTS, stitch contract, CMake, module pages synced. `ctest` 34/34, wiring OK (24), zero new
warnings. Pin `b57b136`. **Parked:** session/device smoke of Library, Time, profile switch.

---

## P1-S5 — Confirm and toast consistency

**Goal:** one destructive/power confirm gesture policy and one toast system across the shell.

**Primary outcome:** one `shell_hold_confirm` model drives every covered confirm with the
documented duration table; System/Users power cycle, update restart, profile delete and gallery
deletes require a hold; gallery/users toasts use `shell_toast_push`/`shell_set_toast`.

**Covers:** B2–B3 · **Sequencing:** independent; P2-S1-T2 reuses the model and adds the shared
gauge renderer. **Status:** implemented 2027-01-01 (`playos-shell` `2280a2f`, pin
`playos-refdistro` `9e7a0b3`).

**Evidence (pre-fix):**
- Existing holds: installer `INSTALLER_HOLD_SECONDS 3.0` (`screen_installer.c:31`, logic
  `:130-194`, gauge `:391-396`); recovery 1.5 s hold (`screen_recovery.c:356-374`, gauge
  `:464-468`).
- Single-A confirms: System power restart/off (`screen_system.c:420-436`) and Restart-to-apply
  (`:367-378`) in the shared modal (`:571-676`); Users power (`screen_users.c:552-593`) and
  profile delete (`:641-651`); gallery screenshot/album delete (`screen_gallery.c:429-455`).
- Local toasts duplicated the shared one: `screen_gallery.c:59-64` + draw `:955-969`;
  `screen_users.c:133-138` + draw `:1312-1325` + busy `:1238`; shared
  `shell_toast_push`/`shell_set_toast`/`shell_toast_draw` (`main.c:828-871`).

**Decisions locked:**
1. **Covered actions (hold A; B cancels):** installer erase 3.0 s; recovery reset/rollback,
   System power/restart-to-apply, Users power/profile-delete and gallery deletes 1.5 s
   (`SHELL_HOLD_CONFIRM_DEFAULT_S`). Exempt: suspend/rest mode, recovery menu Reboot/Shutdown,
   Store uninstall, account unlink, update download/apply/dismiss/retry.
2. **Model API:** pure `src/hold_confirm.[ch]` (`shell_hold_confirm_reset/update/progress`,
   starts on held, cancels on release, fires once at threshold; 0..1 clamped progress).
   Fields: `installer_hold`, `recovery_hold`, `power_hold` (shared System modal),
   `users.power_hold`/`delete_hold`, `gallery.confirm_hold`; reset on modal open/cancel; press
   held through modal open counts; `INSTALL_CARD_HOLD_OFF` preserved for install end cards.
3. **Confirm UI:** all covered modals draw a hold bar + cue; System label `HOLD A`; gallery
   `Hold A to delete`/`Hold A to delete album`.
4. **One toast:** gallery/users `show_message` calls `shell_toast_push` (3.0 / 3.5 s); local
   message fields/draw/busy and `test_shell_state.c:104,108` asserts removed; shared top toast
   also covers gallery viewer mode.

**Required repositories:** `playos-shell` (code + tests); `playos-refdistro` (pin);
`playos-memorymap` (module page).

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S5-T1 | `shell_hold_confirm` pure model + `test_hold_confirm` (CMake target, `SHELL_SOURCES`, `-UNDEBUG` list) | `playos-shell` | done |
| P1-S5-T2 | Installer + recovery adopt model/fields (keep 3.0 / 1.5 s gauges) | `playos-shell` | done |
| P1-S5-T3 | System power/update-restart, Users power/delete, gallery delete hold + gauges; add gallery confirm to main busy | `playos-shell` | done |
| P1-S5-T4 | Migrate gallery/users toasts; delete local fields/draw/busy/test asserts | `playos-shell` | done |
| P1-S5-T5 | Close-out: evidence, pin bump, docs/status | `playos-refdistro` | done |

**Acceptance criteria:**
- [x] Every covered action uses `shell_hold_confirm` with its duration; no tap-confirm remains
      for those actions; installer end-card hold-off preserved.
- [x] Confirm modals show a hold bar + cue while held; gallery confirm forces full rate (main
      busy includes it).
- [x] Gallery and Users use the shared toast; local message fields/draw removed; no duplicate
      rendering paths remain.
- [x] Host test covers progress 0/half/full, fire once, cancel on release, re-arm, reset.
- [x] `ctest` 35/35 (34 + `hold_confirm`), wiring green, zero new warnings.

**Test strategy:** `tests/test_hold_confirm.c` for the pure model; `test_shell_state` for
hold fields/removed message asserts; session/device screenshots of covered confirm modals
(idle + mid-hold) and a gallery/users toast. `test_theme`/`test_settings` (gc-sections) were
verified to link.

**Gotchas:** System modal update/draw is shared by System and Settings; power-confirm and
update-restart share `power_hold` (reset on open); input is level-based
(`shell_input_button_held`); gallery confirm was missing from main's busy set (added); Users
UM_POWER/UM_DELETE are busy via `screen_users_busy`; `draw_viewer` early return hid local
toasts; installer-confirm dedupe stays in P2-S1-T4.

**Implementation (2027-01-01):** `playos-shell` `2280a2f`: new `src/hold_confirm.[ch]` +
`tests/test_hold_confirm.c` (CMake + `-UNDEBUG`); installer 3.0 s and recovery 1.5 s use the
model; System power/restart-to-apply, Users power/profile-delete and gallery deletes gate on
holds with progress bars/cues; `main.c` busy includes `gallery.confirm_kind`; gallery/users
toasts use `shell_toast_push` (local fields/draw/busy removed); `test_shell_state`, `AGENTS.md`
and stitch contract updated. Verification: clean build, `ctest` 35/35, wiring OK (24 screens).
Close-out: pin `9e7a0b3`. **Parked:** confirm-modal/toast session-device screenshots.

---

## P1-S6 — CI and CMake test ergonomics

**Goal:** put build/test guard-rails into automation and make adding a test one correct step.

**Primary outcome:** a `.github` workflow builds and runs all tests plus the wiring check on
every push/PR; adding a host test is one `add_shell_test()` call that always compiles with
`-UNDEBUG`; the `-Werror` and sanitizer policy is recorded and enforced or explicitly parked.

**Covers:** D1–D2 · **Sequencing:** no dependency; baselines include P1-S1..S5; gates P3-S1-T6
and P3-S2-T4. **Status:** placeholder — **implementation-ready (reviewed 2027-01-01)**; not
scheduled.

**Evidence:**
- No `.github/`; `tools/` holds only `check-screen-wiring.sh`. `CONTRIBUTING.md:17` says "all CI
  layers 1–5 must pass before merge", `:33` says `-Werror` in CI.
- `CMakeLists.txt:336-338` — `-Wall -Wextra -Wno-unused-parameter`; no `-Werror`, no sanitizer
  option. One existing warning: `src/settings.c:850` (`-Wformat-truncation`, 3 targets) — a
  `PLAYOS_WERROR=ON` build fails until fixed.
- Tests (`CMakeLists.txt:358-718`): 34 executable `test_*` targets + `screen_wiring` bash
  `add_test` = 35 entries, each repeating sources. Heterogeneous needs: includes
  (`external/raylib/src`, `PLAYOS_INCLUDE_DIR`, `${PLAYOS_RUNTIME_DIR}/include`), defines
  (`_POSIX_C_SOURCE=199309L|200809L`, `_DEFAULT_SOURCE`), libs (`m`, `Threads::Threads`,
  `PLAYOS_LIB`, `PLAYOS_STORE_LIB`), gc-sections options, and a store-lib/source fallback in
  `test_theme`/`test_settings`.
- `CMakeLists.txt:713-717` — the `-UNDEBUG` loop hardcodes 29 of the 34 executables; five
  (`test_downloads`, `test_shell_paths`, `test_store_icons`, `test_store_model`,
  `test_transition`) skip the assert-enabled rebuild (`screen_wiring` is a script, not a
  target).
- `screen_wiring` test (`CMakeLists.txt:580`) runs `tools/check-screen-wiring.sh`.
- CI prerequisites: pkg-config `wayland-client`/`wayland-egl`/`egl`/`glesv2` + `wayland-protocols`
  + `wayland-scanner` (`CMakeLists.txt:13-19,60`); vendored raylib/plutovg/plutosvg (`:120-130`);
  `libplayos` from `playos-platform-api` (stub; ALSA + libcurl dev); `../playos-runtime`
  (`libplayos-trusted`/`libplayos-store`) needing `../playos-refdistro/src/playos-init/ipc`
  (`PLAYOS_IPC_DIR`, `playos-runtime/CMakeLists.txt:9-10`).

**Decisions locked:**
1. **CI workflow:** `.github/workflows/shell-verify.yml` (ubuntu-latest, `push`/`pull_request`):
   checkout `playos-platform-api`, `playos-runtime`, `playos-refdistro` into `_deps/`; install
   `build-essential cmake pkg-config libwayland-dev wayland-protocols libegl1-mesa-dev
   libgles2-mesa-dev libasound2-dev libcurl4-openssl-dev`; build platform-api
   (`-DPLAYOS_BACKEND=stub`, install prefix), runtime (`-DPLAYOS_IPC_DIR=...`), then shell with
   `-DBUILD_TESTS=ON -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DCMAKE_PREFIX_PATH=<prefix>
   -DPLAYOS_RUNTIME_DIR=<runtime>`; build, run `ctest --output-on-failure` and
   `bash tools/check-screen-wiring.sh`.
2. **Flag options + warning fix:** `option(PLAYOS_WERROR)` and `option(PLAYOS_SANITIZE)`
   (default OFF) applying to `playos-shell` + test targets (not vendored libs): `-Werror`;
   `-fsanitize=address,undefined -fno-omit-frame-pointer` at compile+link. Fix
   `src/settings.c:850` so the WERROR job is blocking and green; WERROR and SANITIZE CI jobs
   (blocking if green, else park with recorded output).
3. **CMake helper:** `add_shell_test(<name> SOURCES ... [INCLUDES ...] [DEFINES ...] [LIBS ...]
   [OPTIONS ...] [LINK_OPTIONS ...])` creating `test_<name>` with `src` include, `-Wall -Wextra
   -UNDEBUG` (+ `-Werror`/sanitizer when enabled) and `add_test(NAME <name>...)`. Migrate all 34
   executables (keep per-test needs and the conditional store fallback), delete the hardcoded
   `foreach`; keep `screen_wiring` as its own script test.
4. **Assert guard:** `tools/check-test-flags.sh` reads `compile_commands.json` (fail clearly if
   missing) and asserts every executable `test_*` target carries `-UNDEBUG`; skip
   `screen_wiring`; run as a CI step.
5. **Docs:** update `CONTRIBUTING.md` with the exact CI jobs, local configure/build/ctest/wiring
   commands, dependency setup and flag options; drop the stale CI layers/`-Werror` claims.

**Required repositories:** `playos-shell` (CMake, tests, `.github`, `tools/check-test-flags.sh`,
`CONTRIBUTING.md`, `settings.c` warning fix); `playos-memorymap` (status); no
`playos-refdistro` code change.

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S6-T1 | `.github/workflows/shell-verify.yml` (deps build + configure/build + ctest + wiring + flags check) | `playos-shell` | not started |
| P1-S6-T2 | `add_shell_test()` helper; migrate all 34 executables; delete hardcoded loop | `playos-shell` | not started |
| P1-S6-T3 | `tools/check-test-flags.sh` (`-UNDEBUG` via compile_commands) and CI step | `playos-shell` | not started |
| P1-S6-T4 | `PLAYOS_WERROR`/`PLAYOS_SANITIZE` options, fix `settings.c:850`, WERROR/SANITIZE jobs | `playos-shell` | not started |
| P1-S6-T5 | `CONTRIBUTING.md` truth pass + close-out: evidence, docs/status | `playos-shell` | not started |

**Acceptance criteria:**
- [ ] CI runs configure → build → ctest → wiring check on push/PR and is green on current HEAD.
- [ ] `PLAYOS_WERROR=ON` build is warning-free and its job is blocking; `PLAYOS_SANITIZE` job
      runs ctest (blocking or parked with recorded output); `CONTRIBUTING.md` matches.
- [ ] Adding a host test = one `add_shell_test()` call; `-UNDEBUG` applies automatically to all
      registered executable tests (verified by `check-test-flags.sh`).
- [ ] `ctest` 35/35 passes locally and in CI.

**Test strategy:** local clean `ctest` 35/35, `PLAYOS_WERROR=ON` configure/build (zero
warnings), `PLAYOS_SANITIZE=ON` ctest and `tools/check-test-flags.sh`; verify a temporary
failing-assert probe under the helper is caught, then remove it; the CI PR run is acceptance
evidence.

**Gotchas:** `-UNDEBUG` exists because Release adds `-DNDEBUG` (S49); `test_theme`/`test_settings`
compile `screen_gallery.c` with `--gc-sections` and the conditional store fallback; tests need
different includes/defines/libs so the helper needs optional args; `screen_wiring` has no
target; runtime needs refdistro IPC sources; don't apply `-Werror`/sanitizer flags to vendored
libs (park sanitizer noise if any); `-Wno-unused-parameter` is still needed (P2-S6 revisits).

---

## P1-S7 — Documentation truth pass

**Goal:** make every doc claim about the shell (screens, suites, paths, metadata rule) match the
tree, and resolve the runtime-metadata-read contract conflict.

**Primary outcome:** README, AGENTS and the shell memory-map claims about screens, test counts
and runtime metadata reads match the tree and the spec; no stale screen list, broken spec URL or
contradictory rule remains.

**Covers:** D4 · **Sequencing:** last in Phase 1 — run after P1-S4 (contract reset column),
P1-S5 (hold/toast policy) and P1-S6 (final suite count/helper) so counts are written once.
**Status:** placeholder — not scheduled.

**Evidence:**
- `README.md` still lists 5 screens (`README.md:20-26`), "Start opens settings" (`:35`) and
  links `playos-spec/playos-shell-spec.md` (`:48`) instead of `.../src/playos-shell-spec.md`;
  there are 24 enum screens.
- After P1-S5 the shell `AGENTS.md` counts are current: `AGENTS.md:6` says `ctest 35/35` and
  `:216` says "35 suites" (35 `add_test()`; re-derive after P1-S6).
- `index.md:24` says "122 C/header files, ~38.4k lines …, 28 host test suites" (post-P1-S5
  actual 143 files, ~41.4k lines, 35 suites; re-derive after P1-S6), `:99` says "23-screen
  wiring guard" (guard reports 24) and `:128` says "# 21/21 host suites";
  `devquality.md:20,21,32` says "28"/"21" suites — actual 35 (its `last-verified` is
  2026-12-24 and needs refresh).
- `AGENTS.md:366`: "Do not read from the filesystem for game metadata at runtime…" contradicts
  `playos-spec/src/playos-shell-spec.md:167-180` (Game Discovery scans the games root for
  `manifest.json`, pseudo-code calls it `playos_storage_get_games_root()`) and the code
  (`screen_library.c:307,313` using the real API `playos_storage_get_games_path()`,
  `library_live.c`).
- Stitch contract hint/footer drift was synced in P1-S4; re-check reset column after P1-S5/S6.

**Decisions locked:**
1. **README:** rewrite Screens/Navigation to the current map and point to
   `playos-shell/AGENTS.md` + `playos-memorymap/MODULES/shell/index.md` for detail; fix the spec
   URL to `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/playos-shell-spec.md`;
   document `-DBUILD_TESTS=ON` build/test commands.
2. **Metadata rule:** the shell spec's Game Discovery is authoritative — the shell scans the
   games root (`playos_storage_get_games_path()`) for `manifest.json` on startup/refresh.
   Rewrite the AGENTS "What NOT to Do" bullet to state that allowed path; optionally fix the
   spec pseudo-code's `_root` name to `_path` (`playos_storage.h:114`).
3. **Counts:** derive at edit time (`ctest --test-dir build -N` = 35 post-P1-S5; + P1-S6
   changes; `tools/check-screen-wiring.sh` = 24). AGENTS counts were corrected to 35 by P1-S5
   (verify after S6); update `MODULES/shell/index.md`, `devquality.md` (suite/file/line counts
   and the 23→24 wiring note), and refresh their `last-verified`.
4. **Scope:** docs-only; no code change.

**Required repositories:** `playos-shell` (`README.md`, `AGENTS.md`); `playos-memorymap`
(`index.md`, `devquality.md`); `playos-spec` only for the optional `_root`→`_path` fix.

**Agent task breakdown:**

| Task ID | Task | Primary repo | Status |
|---|---|---|---|
| P1-S7-T1 | Rewrite README screen/navigation + spec URL + build/test section | `playos-shell` | not started |
| P1-S7-T2 | Rewrite the AGENTS metadata-read bullet (allow games-root scan) | `playos-shell` | not started |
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
