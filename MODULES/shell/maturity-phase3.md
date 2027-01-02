# playos-shell — Phase 3 sprint write-ups

> **scope** detailed write-ups for the five Phase 3 (Wave 3) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P3-S1, P3-S2 implemented; P3-S3..S5 realigned after P3-S1) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/assets/`, `playos-shell/CMakeLists.txt`, `playos-tools/sdk/py/playos_cli/session.py` ·
> **cost** ~7.0k tokens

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

**Covers:** D3 (harness) · **Status:** implemented 2027-01-02 (`playos-shell` `857926a`,
`playos-tools` `c49527e`, pin `playos-refdistro` `3830500`). **Sequencing:** after P3-S1;
independent of P3-S3..S5.

**Evidence (2027-01-02):**
- S135 session mode exists: `src/shell_paths.h` honours `PLAYOS_DATA_DIR`/`PLAYOS_RUNTIME_DIR`;
  `PLAYOS_SESSION=1`/`StatusReport session:true` sets About "PlayOS Session", zeroed hw caps and
  honest offline states. `session.py` runs `playos-session`/compositor/shell/overlay, waits for
  `entering main loop`, supports `--size WxH`, `--no-overlay`, `--screenshot FILE`,
  `--screenshot-timeout S` and `--json` (screenshot metadata: `width`, `height`, `bytes`,
  `sha256`, `path`).
- Session payload lives under `$PLAYOS_SDK/session/{bin,lib,share}` and is built by
  `playos-refdistro/scripts/build-host-session.sh` (env `PLAYOS_WORKSPACE` with
  `playos-shell`/`playos-compositor`/`playos-init`/`playos-platform-api`/`playos-runtime`/
  `playos-refdistro`, plus `PLAYOS_DEPS_PREFIX` from `build-host-deps.sh` and
  `PLAYOS_SESSION_OUT`). The CLI launcher `playos-tools/sdk/bin/playos` resolves runtime
  binaries from `$PLAYOS_SDK/session/bin`.
- `PLAYOS_DEBUG_SCREEN=<name>` selects a start screen in `shell_debug_screen_override()`
  (`main.c:1145-1257`; stateful presets + registry lookup) and logs `debug screen override:
  <name>`; `shell_debug_screen_present()` (`main.c:1112`) makes it skip the splash. Normal
  (non-debug) launch enters USERS and `screen_splash_enter()` (`main.c:1641-1642`); shell
  screenshots come from SIGUSR1 (`shell_take_screenshot()` `main.c:566`, log `screenshot ->
  <path> (ok=1)`). Valid canonical debug names include `users`, `home`, `library`, `settings`,
  `store`, `network`, `system`, `about`, `storage`.
- Headless parent: `weston --backend=headless-backend.so --socket=wayland-0` with a 0700
  `XDG_RUNTIME_DIR` and `WAYLAND_DISPLAY=wayland-0` (documented in
  `playos-tools/docs/session.md`). Explicit `--size 1920x1080` avoids the smaller-request clamp
  described in `desktop-session.md`.
- CI: `.github/workflows/shell-verify.yml` has `verify`/`werror`/`sanitize` jobs but no smoke
  job and no compositor/init/tools checkouts; `build-host-deps.sh` needs meson/ninja/git plus
  the `setup-ubuntu.sh` library packages and `weston`.

**Decisions locked:**
1. **Smoke driver.** Add `playos-shell/tools/smoke-session.py` (Python 3 stdlib only; no
   third-party modules); executable via `python3 tools/smoke-session.py`. Options: `--out DIR`
   (default `smoke-artifacts`), `--size 1920x1080`, `--screenshot-timeout 20`, `--per-screen`
   list subset, `--keep`, `--playos PATH` (default `$PLAYOS_BIN` or sibling
   `../playos-tools/sdk/bin/playos`), `--sdk-root DIR` (default `$PLAYOS_SDK` or sibling
   `../playos-tools/sdk`), `--use-parent-display` (default starts headless Weston). Writes
   `report.json` (`playos-shell-smoke-v1`: status, size, per-capture png/bytes/dims/sha256/
   distinct-bytes/duration, logs, parked_reason) and screenshots/logs under `--out`; exit 0 for
   pass or explicit park, 1 for failure.
2. **Headless Weston lifecycle.** Create a temp runtime dir (mode 0700), start
   `weston --backend=headless-backend.so --socket=wayland-0 --log=<out>/weston.log` with
   `XDG_RUNTIME_DIR`/`WLR_BACKENDS=headless`, wait up to 10 s for the socket, and terminate/reap
   the Weston process group in `finally`. Each capture gets an isolated temp
   `PLAYOS_SESSION_ROOT`; invoke `playos session --size 1920x1080 --no-overlay --screenshot
   <png> --screenshot-timeout 20 --json` with `start_new_session=True`, a hard per-capture
   timeout and process-group kill on timeout; assert the session pid file is gone and no CLI
   child remains after exit. If `weston`, the CLI, or the session payload binaries are missing,
   park by default (report `status=parked`, print `PARKED: <reason>`, exit 0); Weston start
   failures, compositor/shell crashes and missing screenshots fail.
3. **Screen matrix.** Default 10 captures: `splash` (normal launch, `PLAYOS_DEBUG_SCREEN`
   unset: USERS picker + splash overlay), then debug screens `users`, `home`, `library`,
   `settings`, `store`, `network`, `system`, `about`, `storage` (`--no-overlay`,
   `PLAYOS_DEBUG_SCREEN=<name>`). Assert `shell.log` has `entering main loop` for all, plus
   `debug screen override: <name>` for debug captures and no such line for `splash`.
4. **PNG/evidence validation.** Pure-Python validation independent of the CLI: PNG signature;
   IHDR length/type/CRC; dimensions equal 1920x1080; bit depth 8; color type 2/6; file ≥4096
   bytes; collect IDAT chunks, `zlib.decompress`, expected inflated length
   `height*(1+width*channels)`, and ≥16 distinct byte values (non-blank heuristic); recomputed
   `sha256` equals the CLI metadata. Require all 10 screenshot hashes to be unique (pairwise
   distinctness catches stuck navigation/failed screen switch). No golden pixel hashes (llvmpipe
   and font rendering vary across hosts); record hashes/dims/bytes in `report.json`.
5. **CI smoke job.** Add `smoke` to `.github/workflows/shell-verify.yml` (timeout ~45 min):
   checkout shell + `_deps/{playos-platform-api,playos-runtime,playos-refdistro,
   playos-compositor,playos-init,playos-tools}`; apt-install the `setup-ubuntu.sh` host
   prerequisites plus `weston`; build host deps into `$RUNNER_TEMP/playos-deps`
   (`actions/cache` keyed on refdistro `versions.lock` hash, skip when `env.sh` is cached);
   arrange a temp workspace (`$RUNNER_TEMP/playos-ws`) with symlinks `playos-shell ->
   $GITHUB_WORKSPACE` and sibling checkouts, then run
   `PLAYOS_WORKSPACE=$ws PLAYOS_DEPS_PREFIX=... PLAYOS_SESSION_OUT=$RUNNER_TEMP/sdk/session
   _deps/playos-refdistro/scripts/build-host-session.sh`; run
   `python3 tools/smoke-session.py --playos _deps/playos-tools/sdk/bin/playos --sdk-root
   $RUNNER_TEMP/sdk --out smoke-artifacts --keep`; upload `smoke-artifacts/` with
   `actions/upload-artifact@v4` (`if: always()`). Missing weston/payload parks with a notice;
   real failures fail the job.
6. **Navigation smoke (best effort).** Session docs record that input injection/uinput is
   unavailable; no navigation-injection work is required. Document the parked limitation in
   the report/docs; screen-matrix coverage relies on debug-screen selection.
7. **Docs.** Update `playos-tools/docs/session.md` with the shell smoke command/CI note and
   `playos-shell/{README.md,AGENTS.md}` with the driver command, CI job and parked limitations
   (also correct README's stale host-suite count). No new C test suite: `ctest` stays 40/40,
   flags 39.

**Work packages (done):**
- **P3-S2-T1 Smoke driver.** `tools/smoke-session.py` with Weston lifecycle, per-screen runs,
  JSON report, exit codes and `--keep`.
- **P3-S2-T2 Screen matrix + PNG validation.** Matrix/splash rules, log-marker assertions,
  pure-Python PNG/IDAT non-blank and distinct-hash checks.
- **P3-S2-T3 Navigation smoke.** Document input-injection parking; no driver requirement.
- **P3-S2-T4 CI smoke job.** Add `smoke` job (checkouts, apt/Weston, host-deps cache/session
  payload build, driver run, artifact upload).
- **P3-S2-T5 Docs.** `session.md`, README, `AGENTS.md`, report schema/parked limits.

**Acceptance criteria:**
- [x] CI boots the real shell in session mode under headless Weston and captures the 10-image
      matrix; each image passes signature/IHDR/1920x1080/size/non-blank and unique-hash checks.
- [x] Driver fails non-zero on CLI error, blank/uniform frame, wrong dimensions, duplicate
      image, missing log marker or timeout; missing Weston/payload parks explicitly (`PARKED:`
      + `status=parked`, exit 0).
- [x] Cleanup leaves no Weston/session processes, no session pid file and no temp roots unless
      `--keep`; artifacts/report uploaded even on failure.
- [x] `PLAYOS_DEBUG_SCREEN` selection is verified in the harness; commands/parked gaps
      documented; no device dependency; `ctest` 40/40, wiring/flags unchanged.

**Implementation (2027-01-02):** `playos-shell` `857926a` (driver, workflow, README/AGENTS,
`.gitignore`), `playos-tools` `c49527e` (`docs/session.md`), pin `playos-refdistro` `3830500`:
- `playos-shell/tools/smoke-session.py` (stdlib only): starts headless Weston in a 0700 temp
  `XDG_RUNTIME_DIR` (`wayland-0`), runs each capture with an isolated `PLAYOS_SESSION_ROOT` via
  `playos session --size WxH --no-overlay --screenshot --json` in its own process group with a
  hard timeout, validates PNG structure/IHDR/CRC/dimensions/8-bit RGB-RGBA/≥4096 bytes/inflated
  IDAT length/≥16 distinct bytes, checks `shell.log` markers (`entering main loop`,
  `debug screen override: <name>` on debug captures only, `screenshot -> ... (ok=1)`), requires
  10 unique hashes, writes `report.json` (`playos-shell-smoke-v1`) plus screenshots/logs, and
  parks (`PARKED:`, exit 0) only when `weston`, the CLI, session binaries or shell assets are
  missing. `--screens/--per-screen`, `--keep`, `--playos`, `--sdk-root`,
  `--use-parent-display`.
- CI `smoke` job in `.github/workflows/shell-verify.yml` (45 min): checks out shell +
  `_deps/{playos-platform-api,playos-runtime,playos-refdistro,playos-compositor,playos-init,
  playos-tools}`, installs host prerequisites + `weston`, caches `$RUNNER_TEMP/playos-deps`
  keyed on `versions.lock`, builds the host session payload through a symlinked temp
  `PLAYOS_WORKSPACE`, runs the driver and uploads `smoke-artifacts/` with `if: always()`.
- Verification: full 10/10 matrix passed locally under headless Weston (~12 s; PNGs 145–315 KB,
  all hashes unique); parked path (`weston` absent) prints `PARKED:` and exits 0; unknown
  `--screens` and bad `--size` exit 1; `ctest` 40/40, wiring OK (24), flag audit OK (39),
  `check-sdk-docs` 842 checks; no C changes so `PLAYOS_WERROR`/sanitizer behaviour is unchanged.
- **Parked:** first run of the CI `smoke` job (remote workflow execution) and navigation via
  injected input (uinput unavailable; screens selected with `PLAYOS_DEBUG_SCREEN`).

**Gotchas:** `--screenshot` waits for `entering main loop` then SIGUSR1 and exits the session
itself; debug screens skip splash, so `splash` must be a separate normal launch; use explicit
`--size 1920x1080` to avoid output clamping; `--no-overlay` avoids OSK startup; `PLAYOS_SDK`
must contain `session/` (CLI launcher keeps its own `py/`); `PLAYOS_WORKSPACE` needs the sibling
layout via symlinks in CI; Weston `XDG_RUNTIME_DIR` must be 0700; kill process groups on timeout;
do not commit artifacts (`smoke-artifacts/` is gitignored); avoid golden pixel hashes; only
missing weston/payload may park; host-deps build is heavy so cache by `versions.lock` hash and
keep the job timeout bounded.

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
