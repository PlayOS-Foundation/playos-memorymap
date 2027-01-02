# playos-shell — Phase 3 sprint write-ups

> **scope** detailed write-ups for the five Phase 3 (Wave 3) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (realigned after P2 + S154 licensing) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/assets/`, `playos-shell/CMakeLists.txt`, `playos-tools/sdk/py/playos_cli/session.py` ·
> **cost** ~4.0k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan),
[`maturity-phase1.md`](maturity-phase1.md) and [`maturity-phase2.md`](maturity-phase2.md).
Every sprint below is a **placeholder write-up**: not yet a
`playos-spec/src/sprints/**` document and without a spec sprint number. Local IDs (`P3-S<n>`,
tasks `P3-S<n>-T<k>`) hold until scheduled.

Phase 3 goal: convert device-only verification into repeatable automation, finish asset
compliance, and close the remaining long-run/localization gaps. It builds on Phase 1's
deliverables — `shell-verify` CI + `add_shell_test()` helper (P1-S6), `shell_tail_parse()`
(P1-S1), docs truth (P1-S7) — and Phase 2's refactors.

---

## P3-S1 — Pure-model extraction and host tests

**Goal:** move screen-trapped logic into pure, host-testable models so regression coverage grows
beyond the 37 existing model suites.

**Evidence:**
- Installer: P1-S1 moved the scan into `src/shell_probes.c` — `installer_is_virtual()`
  (`:208`), `installer_read_text()` (`:223`), `installer_boot_disk()` (`:268`) and
  `installer_disks_run()` (`:297`) mix `/sys/block` I/O with selection rules (virtual names,
  boot-disk skip, removable skip, `sectors*512`, `"model - N GB"` label via decimal GB) — none
  host-tested.
- Gallery: `screen_gallery.c:66` `entry_path()`, `:166` `name_trim()`, `:186` `move_entry_to()`,
  `:318` `delete_album()` — album/target path logic untested (only `gallery_scan` is covered by
  `test_gallery`).
- Recovery: **done in P1-S1** — the tail parser is now pure `shell_tail_parse()` in
  `src/io_util.c` (used by `recovery_log_tail()` and the cached content view) and covered by
  `tests/test_shell_probe.c`; no remaining extraction work here.
- Users: `screen_users.c:262` `users_name_trim()`, `:282` `users_name_ok()` (length 1–32,
  non-control) untested.
- System: `screen_system.c:158-288` (System `:158-262`, Power `:264-288`) item count/label/value
  tables.

**Work packages:**
- **P3-S1-T1 Installer model.** Extract the name/boot-disk/removable filters and label
  formatting into a pure module (e.g. `installer_model.c/.h`); the probe job
  `installer_disks_run()` in `src/shell_probes.c` (P1-S1) feeds it sysfs values. Tests: virtual
  names, boot-disk skip, removable skip, GB label formatting, bounds.
- **P3-S1-T2 Gallery path ops.** Extract `entry_path`, `name_trim`, target-path construction and
  album-name validation into a pure module. Tests: traversal rejection (`..`, `/`), empty/trimmed
  names, album vs root paths, truncation/buffer bounds.
- **P3-S1-T3 Recovery log tail — done in P1-S1.** `shell_tail_parse()` (`src/io_util.c`) is the
  pure tail→lines ring buffer used by `recovery_log_tail()` and the cached content view;
  `tests/test_shell_probe.c` covers >8 KB tail handling, 16-line ordering, blank-line skipping,
  long lines and empty input. No remaining task; keep the coverage when the screen changes.
- **P3-S1-T4 Users name validation.** Extract `users_name_trim`/`users_name_ok` (or
  `shell_profile_name_valid`) to a pure module with tests (empty, 33 chars, control chars,
  whitespace trimming, byte policy).
- **P3-S1-T5 System item tables.** Extract pure label/value rows/actions where feasible; tests
  for counts and strings; keep IPC calls in the screen.
- **P3-S1-T6 Suite registration.** Register the new suites through the `add_shell_test()` helper
  from P1-S6 (it exists now and applies `-UNDEBUG`/`-Werror`/sanitizers automatically); the tree
  currently has 37 suites — `shell_probe` (P1-S1), `fd_table` (P1-S2), `render_math` (P1-S3),
  `hold_confirm` (P1-S5), `motion` (P2-S3) and `screen_registry` (P2-S4) were added and
  `xmb_layout` was removed in P1-S4.

**Acceptance criteria:**
- [ ] Each named function lives in a pure host-testable module and the screen calls it (no
      duplicated inline logic).
- [ ] New suites cover normal/boundary/negative cases for installer filters+labels, gallery
      paths/names, users names and system row tables (recovery tail order is already covered by
      P1-S1's `shell_probe` suite).
- [ ] No behavioural change (labels/paths identical); `ctest` green with the new suites;
      `check-screen-wiring.sh` passes.

---

## P3-S2 — Headless shell smoke harness

**Goal:** boot the real shell, navigate and screenshot it under headless Weston in CI, removing
part of today's Ally-only verification burden.

**Evidence:**
- S135 desktop-hosted session exists: `playos-shell/src/shell_paths.h` overrides
  `PLAYOS_DATA_DIR`/`PLAYOS_RUNTIME_DIR`; session mode comes from `StatusReport` `session:true`
  or `PLAYOS_SESSION=1`, with honest gating (About "PlayOS Session", hw caps zeroed, System
  update/install `unavailable`, Store/Network offline states).
- Tooling: `playos-tools/sdk/py/playos_cli/session.py` (`playos session … --screenshot`),
  `playos-tools/docs/session.md`, `playos-spec/src/desktop-session.md`; headless Weston
  (`--backend=headless-backend.so`) is already used by S137/S139 verification.
- `PLAYOS_DEBUG_SCREEN=<name>` selects a start screen for screenshots without controller input
  (dev only, `shell_debug_screen_override()` `main.c:1145-1257`).
- Today: `.github/workflows/shell-verify.yml` (P1-S6) has `verify`/`werror`/`sanitize` jobs
  (host build + ctest + wiring/flags checks), but no host run of the shell screens in CI.

**Work packages:**
- **P3-S2-T1 Smoke driver.** Add a repo script (e.g. `tools/smoke-session.sh` or Python) that
  starts headless Weston, runs the session launch with `--screenshot FILE`/debug screen,
  validates `ok:true`/exit 0, PNG signature+IHDR dims+non-blank heuristic, and reaps all
  processes; supports `--keep` for artifacts.
- **P3-S2-T2 Screen matrix.** Pick a stable capture set (splash→users, home, library, settings,
  store, network offline, about, system, storage) and assert per-screen expectations (non-blank,
  expected accent/heading region or recorded hash with documented tolerance). Note: splash is
  only shown on a normal (non-debug) launch, because `PLAYOS_DEBUG_SCREEN` bypasses it — capture
  splash separately from the debug-screen captures.
- **P3-S2-T3 Navigation smoke (best effort).** Where session-mode input injection is available
  (virtual pad/uinput), exercise D-pad/A/B and assert the screen changes; document what stays
  parked (overlay OSK, touch).
- **P3-S2-T4 CI wiring.** Add a `smoke` job to the `shell-verify` workflow (P1-S6) with Weston
  installed; park explicitly (not fail) when Weston is unavailable; upload screenshots/logs as
  artifacts.
- **P3-S2-T5 Docs.** Document the exact commands and the parked gaps in
  `playos-tools/docs/session.md` and/or the shell README/AGENTS.

**Acceptance criteria:**
- [ ] CI boots the real shell in session mode under headless Weston and captures the full screen
      matrix; every image validates (signature/IHDR/size/non-blank); process cleanup is clean.
- [ ] The job fails on non-zero exit, blank frame, or unexpected screen; missing-Weston hosts
      park explicitly.
- [ ] `PLAYOS_DEBUG_SCREEN` selection works in the harness; commands documented.
- [ ] No device dependency; run finishes in a few minutes and complements the Ally suites.

---

## P3-S3 — Asset compliance and size

**Goal:** ship only licensed art and fonts, and cut asset payload with deterministic font
subsetting.

**Evidence (2027-01-02, after S154 licensing):**
- `assets/xmb/library/*.png` — 12 original 384×384 PlayOS placeholder covers (~47 KB total)
  with `LICENSE` + `README.md`; they contain no third-party game art. `assets/bg-concept.png`,
  `assets/PressStart2P-Regular.ttf` and `assets/VT323-Regular.ttf` were removed (S154);
  `assets/Silkscreen-{Regular,Bold}.ttf` remain and are covered by
  `assets/fonts/LICENSE-Silkscreen.txt`. `assets/xmb/icons/LICENSE` and
  `assets/media_bar/icons/LICENSE` exist.
- Full TTFs ship while only 96 codepoints load (`render_util.c:759-770`: ASCII 32–126 +
  U+2022 bullet): Inter 412/420 KB, Ubuntu 352/339 KB, IBM Plex 173–210 KB, Space Grotesk
  69 KB ×2, Space Mono 99 KB (+ Silkscreen 31/32 KB).
- CMake installs assets matching `*.bmp *.ttf *.png *.svg LICENSE LICENSE-*.txt README`
  (`CMakeLists.txt:355-360`); root `LICENSE`/`NOTICE`/`THIRD_PARTY_NOTICES.md` are installed.
  Repository licensing is gated by `tools/check-license.sh` + `.github/workflows/license.yml`
  (SPDX headers and root license files), not yet by per-asset-directory checks.
- `assets/media_bar/icons/` remains as the last-resort icon fallback (LICENSE present).

**Work packages:**
- **P3-S3-T1 Cover art disposition.** Keep the S154 original placeholder covers (LICENSE +
  README) or replace with final original artwork; record the decision; no third-party game art.
- **P3-S3-T2 License completeness.** Confirm every shipped font/icon/art directory has a license
  (Silkscreen covered under `assets/fonts/LICENSE-Silkscreen.txt`; PressStart2P/VT323 removed);
  keep names matching the CMake install globs.
- **P3-S3-T3 Font subsetting.** Add a deterministic tool (e.g. `tools/subset-fonts.sh` using
  `pyftsubset`) generating subset TTFs for the used codepoints (extensible for P3-S5 locales),
  committed or reproducible in CI; record before/after size; keep license texts.
- **P3-S3-T4 Unused-asset audit.** Confirm the removed legacy files stay gone; audit retained
  `assets/media_bar/icons/` and root Silkscreen fonts for references and justify fallbacks.
- **P3-S3-T5 License gate.** Extend `tools/check-license.sh` (already run by `license.yml`) with
  asset-directory assertions (`assets/xmb/library/LICENSE`+README, `assets/xmb/icons/LICENSE`,
  `assets/media_bar/icons/LICENSE`, `assets/fonts/LICENSE-*`); keep it in CI.

**Acceptance criteria:**
- [ ] Original placeholder covers retained/finalised with LICENSE+README; every shipped font is
      licensed and license files are installed by CMake.
- [ ] Font subsetting reduces asset payload measurably (record numbers); the shell renders
      identically (screenshots/fallback check).
- [ ] Retained fallback assets justified; the extended license gate runs in CI.
- [ ] `ctest` 37/37, wiring green; build/install unaffected.

---

## P3-S4 — Suspend-safe time and long-run verification

**Goal:** make timer behaviour across suspend explicit and correct, and establish soak/perf-budget
evidence for long-running sessions.

**Evidence:**
- Backend timing uses `CLOCK_MONOTONIC`: `external/raylib/src/platforms/rcore_playos.c:585-591`
  `platform_now_s()` and `:735-744` `GetTime()`; MONOTONIC freezes during s2idle, so
  `elapsed_time`-driven timers (toasts `toast_until`, `screen_change_until`, `audio_next_retry`,
  `bg_anim_time`, retry backoffs) pause while suspended.
- The shell already detects suspend via `CLOCK_BOOTTIME` advancing while `CLOCK_MONOTONIC`
  stays frozen (`main.c:214` `shell_audio_resume_check()`, S97 audio/evdev reinit) — so resume
  detection and `elapsed_time` use different clocks (verified current; P2-S5 moved the retry/
  boot-delta timers to `s->ui_audio->next_retry`/`boot_delta`). `bg_anim_time` advances in
  `main.c:1918`.
- Perf/soak tooling exists: PERF records (`perf_stats.c`, scene tags), devd
  `profile`/`monitor`/`bench`, `playos-tools/tools/playos-dev/suites/shell-scenes.json` + Ally
  baselines; no soak script in the shell repo.

**Work packages:**
- **P3-S4-T1 Timer inventory.** List every `elapsed_time`/`CLOCK_MONOTONIC`-driven timer and
  decide intended suspend behaviour per timer (pause vs continue: toasts/animations vs retry,
  status refresh, screenshot flash, audio retry).
- **P3-S4-T2 Clock policy.** Implement the chosen policy in `rcore_playos.c` (e.g. make pacing
  clock explicitly monotonic and provide a boottime-based wall elapsed, or apply a resume
  offset) or a shell helper; adjust `main.c` timers accordingly; keep the existing pacing
  deadline reset (`now - deadline > 0.25`) correct.
- **P3-S4-T3 Resume verification.** Exercise suspend/resume (device or simulated clock jump in
  session/host) and assert timers behave as specified (no stuck retry/backoff, toasts expire or
  pause as designed, idle stays 1 fps).
- **P3-S4-T4 Soak + perf budget.** Add a soak harness (session mode or Ally via devd) that runs
  representative screens/game for an extended period and samples CPU/RSS/PERF; document pass
  thresholds (no crash, no leak trend, idle ~1 fps, active p50/p95 budget) and record a run.
- **P3-S4-T5 Evidence/gotcha.** Record results in the sprint result; if a trap surfaces, add a
  `G-###` entry via `RECIPES/10-add-gotcha.md`.

**Acceptance criteria:**
- [ ] Timer inventory complete and implemented; after resume no timer is stuck and none fires
      unexpectedly (device or simulated evidence).
- [ ] Frame pacing remains correct after resume; idle/fps policy unchanged.
- [ ] Soak/perf run recorded with duration/screens/metrics against documented thresholds; no
      crash or leak trend.
- [ ] `ctest` 37/37; docs (module page/AGENTS) updated for the clock policy.

---

## P3-S5 — Localization readiness

**Goal:** route user-facing strings through a resource seam with English defaults, aligned with
the glyph pipeline.

**Evidence:**
- User-facing text is hardcoded English in draw/action code throughout the screens (e.g.
  `"Library sorting"` `screen_library_view.c:596`, `"Profile editing"` `screen_profile.c:180`,
  Network/Media/Account strings passim; dozens of literal `render_draw_text*` strings plus
  `snprintf`-built messages).
- No i18n module, locale files or string-id table exist in the shell.
- `render_util.c:759-770` loads only codepoints 32–126 plus U+2022 (bullet); non-ASCII glyphs
  would not render even if translated strings existed.
- Existing precedent: `playos-tools` S130 `playos asset check` locale rules
  (`assets/locales/<locale>.json`, `en.json` baseline/parity) apply to *games*, not the shell.
- Settings/Appearance already owns per-user `font` and `text_scale`, the natural neighbour of a
  `language` setting.

**Work packages:**
- **P3-S5-T1 String seam.** Add a string-id/module seam (e.g. `shell_strings.c/.h` with
  `SHELL_STR_*` + `shell_str(id)`) backed by an English table; extract the highest-traffic
  screens first (Users/Home/Library/Store/Settings/System/Network/Account) and record progress.
  P2-S2 has settled placeholder wording; extract strings once.
- **P3-S5-T2 Locale setting + lookup.** Add a `language` setting (default `en`) next to
  `font`/`text_scale`; lookup falls back to English for missing locale/id; keep `%` format
  placeholders safe.
- **P3-S5-T3 Glyph plan.** Choose supported charsets/locales and extend the font loading
  (`load_first_font` codepoint list or dynamic glyph loading) in coordination with P3-S3
  font subsetting.
- **P3-S5-T4 Pseudo-locale/overflow check.** Add a dev-only pseudo-locale or string-expansion
  test to catch clipped/overflowing layouts using the `_clipped` renderer.
- **P3-S5-T5 Tests.** Host test for lookup/fallback and format safety (via `add_shell_test()`);
  a coverage check (grep/allowlist) that audited screens use the seam rather than literal
  strings.

**Acceptance criteria:**
- [ ] String seam exists and is documented; audited screens fetch text via `shell_str()` with a
      recorded allowlist for remaining sites.
- [ ] Missing/partial locale falls back to English without errors; English UI unchanged.
- [ ] Glyph pipeline renders the chosen charset (sample evidence); subsetting includes those
      codepoints.
- [ ] Pseudo-locale/overflow check exists (dev-only); host test covers lookup and formatting.
- [ ] `ctest` 37/37, wiring green, zero warnings.
