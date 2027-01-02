# playos-shell — Phase 3 sprint write-ups

> **scope** detailed write-ups for the five Phase 3 (Wave 3) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P3-S1 implemented; P3-S2..S5 realigned after P3-S1) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/assets/`, `playos-shell/CMakeLists.txt`, `playos-tools/sdk/py/playos_cli/session.py` ·
> **cost** ~5.3k tokens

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
beyond the pre-sprint 37 model suites (now 40).

**Covers:** D3 (models) · **Status:** implemented 2027-01-02 (`playos-shell` `b66e69f`, pin
`playos-refdistro` `407eb6a`). **Sequencing:** after Phase 2; independent of P3-S2..S5.

**Evidence (2027-01-02):**
- Installer (`src/shell_probes.c`): `installer_is_virtual()` (`:208`), `installer_read_text()`
  (`:223`), `installer_base_name()` (`:242`), `installer_boot_disk()` (`:268`) and
  `installer_disks_run()` (`:297`) mix `/sys/block`+`/proc/mounts` I/O with selection rules
  (virtual prefixes, boot-disk skip, removable skip, `sectors*512`, `"model - N GB"` decimal GB)
  — none host-tested.
- Gallery (`src/screen_gallery.c`): `entry_path()` (`:66`), `name_trim()` (`:166`),
  `move_entry_to()` (`:186`) and `delete_album()` (`:318`) hold album/root path and album-name
  logic; more `s->gallery.dir` paths are open-coded at `:101,127,195-200,251,261,272,302-304,
  334-335,342,430`; only `gallery_scan` is covered by `test_gallery`.
- Recovery: **done in P1-S1** — `shell_tail_parse()` in `src/io_util.c` (used by
  `recovery_log_tail()` and the cached content view) is covered by `tests/test_shell_probe.c`
  (>8 KB tail, 16-line ordering, blank skipping, long lines, empty input); no remaining work.
- Users (`src/screen_users.c:262,282`): `users_name_trim()`/`users_name_ok()` (1–32 bytes,
  rejects control chars) are untested.
- System (`src/screen_system.c:145-288`): static `k_system_labels[11]`/`k_power_labels[3]`,
  `screen_system_item_{count,label,value}()` (count calls `screen_developer_available()` at
  `screen_developer.c:31`, which uses `access()`; values switch on `s->update_flow`,
  `session_mode`, install/screenshot/account/profile fields) and `screen_power_item_*()`.

**Decisions locked:**
1. **Installer model (`src/installer_model.[ch]`, pure).** Extract:
   - `int installer_model_is_virtual(const char *name);` (same prefixes; NULL/empty → 1)
   - `void installer_model_base_name(const char *dev, char *out, size_t out_sz);` (strip path,
     trailing partition digits and the `p` separator: `nvme0n1p2`→`nvme0n1`, `sda3`→`sda`,
     `mmcblk0p1`→`mmcblk0`; preserve current behaviour)
   - `int installer_model_boot_disk(const char *mounts_text, char *out, size_t out_sz);`
     (two passes in order `/data` then `/` over `/proc/mounts` text, only `/dev/*` devices,
     base-name; returns 1 when found)
   - `int installer_model_disk_eligible(const char *name, const char *boot_disk,
     const char *removable_text);` (rejects hidden `.`, virtual, boot disk, removable `"1"`)
   - `void installer_model_label(const char *model, unsigned long long sectors, char *out,
     size_t out_sz);` (empty model → `"disk"`, `sectors*512` / 1e9 decimal GB, `"%s - %llu GB"`)
   `installer_read_text()` and the `/sys/block` walk stay in `shell_probes.c`;
   `installer_boot_disk()` reads `/proc/mounts` into a bounded buffer and calls the pure parser;
   `installer_disks_run()` uses eligibility + label (paths/labels identical).
2. **Gallery paths (extend `src/gallery_scan.[ch]`; no new suite).** Add
   `void gallery_trim_name(const char *in, char *out, size_t out_sz);`,
   `int gallery_album_name_normalize(const char *raw, char *out, size_t out_sz);` (trim +
   `gallery_album_name_valid`), `void gallery_entry_path(const char *root, const char *album,
   const char *name, char *out, size_t out_sz);` (`root/album/name` or `root/name`) and
   `void gallery_album_path(const char *root, const char *album, char *out, size_t out_sz);`;
   include `<stddef.h>` for `size_t`. Replace `entry_path`/`name_trim` and every open-coded
   path above; `move_entry_to`/`delete_album` keep `stat`/`rename`/`rmdir`/`rescan`.
   Extend `tests/test_gallery.c`: trim, album-name normalize/traversal (`..`, `/`, empty,
   reserved), album vs root paths, truncation/buffer bounds.
3. **User name (`src/user_name.[ch]`, pure).** Add `void user_name_trim(const char *in, char
   *out, size_t out_sz);` and `bool user_name_valid(const char *name);` (1..32 bytes, rejects
   `<0x20` and `0x7f`, UTF-8 high bytes allowed, NULL invalid); `screen_users.c` calls them and
   deletes the statics; `tests/test_user_name.c` covers empty/1/32/33/control/NUL/whitespace/
   UTF-8/buffer truncation.
4. **System model (`src/system_model.[ch]`, pure).** Add `struct system_item_inputs` snapshot
   (`session_mode`; update phase/version/percent/error/applied/bundle scanning+found; install
   checking/present; screenshot_enabled; account linked/reauth/name; profile signed_in/name;
   battery_percent for power) and pure functions `system_item_count(bool developer_available)`,
   `system_item_label(int item, bool developer_available)`,
   `system_item_value(const struct system_item_inputs *, int item, char *out, size_t outsz)`,
   `system_power_item_count(void)`, `system_power_item_label(int item)`,
   `system_power_item_value(int battery_percent, int item, char *out, size_t outsz)`.
   `system_model.h` includes `update_flow.h` for phase constants only. `screen_system.c` keeps
   `screen_*` wrappers (build snapshot from `s`/`s->update_flow`/`s->account_ui`/
   `s->power_info`, `screen_developer_available()` for count/label) and all actions/IPC/toasts/
   modals; `tests/test_system_model.c` covers counts 11/12, labels/out-of-range, each update
   phase, session `unavailable`, items 4/8/9/10, account linked/reauth/unlinked, profile names,
   power count/labels/battery values.
5. **Recovery tail:** no new work; keep `shell_tail_parse()`/`test_shell_probe` coverage.
6. **Suites/registration.** New suites `installer_model`, `user_name`, `system_model` via
   `add_shell_test()`; `gallery` and `shell_probe` extend in place. Add the three pure `.c`
   files to `SHELL_SOURCES`. `ctest` 37 → 40/40; `check-test-flags` 36 → 39 executable targets;
   update `AGENTS.md` suite list/count and memorymap counts.

**Work packages (done):**
- **P3-S1-T1 Installer model.** `installer_model.[ch]` + `shell_probes.c` adoption +
  `test_installer_model.c`.
- **P3-S1-T2 Gallery paths.** Extend `gallery_scan.[ch]`, migrate `screen_gallery.c` path/
  name sites, extend `test_gallery.c`.
- **P3-S1-T3 Recovery tail.** Done in P1-S1; retain coverage.
- **P3-S1-T4 Users name.** `user_name.[ch]` + `screen_users.c` adoption + `test_user_name.c`.
- **P3-S1-T5 System model.** `system_model.[ch]` + `screen_system.c` wrappers +
  `test_system_model.c`.
- **P3-S1-T6 Registration/docs.** CMake sources/tests, counts, `AGENTS.md`, memorymap.

**Acceptance criteria:**
- [x] Named functions live in pure modules (`installer_model`, `gallery_scan`, `user_name`,
  `system_model`); screens call them with no duplicated inline logic.
- [x] No behavioural change: installer paths/labels/filtering and gallery paths/names are
  byte-identical for existing inputs; system labels/values match all current branches; IPC/
  actions stay in screens.
- [x] New/extended suites cover normal/boundary/negative cases for all four areas; recovery tail
  stays covered by `shell_probe`.
- [x] `ctest` 40/40, wiring OK (24), `check-test-flags` OK (39), `PLAYOS_WERROR=ON` clean.

**Implementation (2027-01-02):** `playos-shell` `b66e69f`, pin `playos-refdistro` `407eb6a`:
added pure `installer_model.[ch]` (virtual/base-name/mounts boot-disk/eligibility/label) wired
into `shell_probes.c`; extended `gallery_scan.[ch]` with trim/normalize/entry/album path
helpers and migrated all `screen_gallery.c` path sites; added `user_name.[ch]` (trim/valid) with
`screen_users.c` adoption; added `system_model.[ch]` (`system_item_inputs` snapshot, labels/
values, power helpers) with `screen_system.c` wrappers (actions/IPC stay in screen); three new
`add_shell_test()` suites plus extended `test_gallery`. Verification: clean + `PLAYOS_WERROR=ON`
build, `ctest` 40/40, wiring OK (24), flag audit OK (39), zero warnings; grep audit shows no
duplicated installer/user-name helpers or gallery path `snprintf`s in screens. **Parked:**
debug/session smoke of Installer disk list, Gallery albums/move/delete, Users add/rename and
System/Power screens.

**Gotchas:** `installer_model` stays I/O-free (caller passes mounts text/sysfs strings);
`/proc/mounts` `/data`-before-`/` order preserved; `system_model` snapshots `update_flow`
strings before the call; `screen_developer_available()` stays in the wrapper; new test targets
compile without `-Wno-unused-parameter`.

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
  (`CMakeLists.txt:360-363`); root `LICENSE`/`NOTICE`/`THIRD_PARTY_NOTICES.md` are installed.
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
- [ ] `ctest` 40/40, wiring green; build/install unaffected.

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
- [ ] `ctest` 40/40; docs (module page/AGENTS) updated for the clock policy.

---

## P3-S5 — Localization readiness

**Goal:** route user-facing strings through a resource seam with English defaults, aligned with
the glyph pipeline.

**Evidence:**
- User-facing text is hardcoded English in draw/action code throughout the screens (e.g.
  `"Library sorting"` `screen_library_view.c:596`, `"Profile editing"` `screen_profile.c:180`,
  Network/Media/Account strings passim; dozens of literal `render_draw_text*` strings plus
  `snprintf`-built messages).
- P3-S1 moved installer disk labels into `installer_model.c` and System/Power item labels/values
  into `system_model.c`; the seam/audit must include those pure models (their English strings
  no longer live in `screen_system.c`).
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
  screens first (Users/Home/Library/Store/Settings/System/Network/Account) plus the P3-S1 pure
  models (`system_model.c`, `installer_model.c`) and record progress. P2-S2 has settled
  placeholder wording; extract strings once.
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
- [ ] `ctest` 40/40, wiring green, zero warnings.
