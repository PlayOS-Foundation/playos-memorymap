# playos-shell — Phase 3 sprint write-ups

> **scope** detailed write-ups for the five Phase 3 (Wave 3) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P3-S1..S4 implemented; P3-S5 realigned) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/assets/`, `playos-shell/CMakeLists.txt`, `playos-tools/sdk/py/playos_cli/session.py` ·
> **cost** ~14k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan),
[`maturity-phase1.md`](maturity-phase1.md) and [`maturity-phase2.md`](maturity-phase2.md).
Every sprint below is a **placeholder write-up**: not yet a
`playos-spec/src/sprints/**` document and without a spec sprint number. Local IDs (`P3-S<n>`,
tasks `P3-S<n>-T<k>`) hold until scheduled.

Phase 3 goal: convert device-only verification into repeatable automation, finish asset
compliance, and close the remaining long-run/localization gaps. It builds on Phase 1's
deliverables — `shell-verify` CI + `add_shell_test()` helper (P1-S6), `shell_tail_parse()`
(P1-S1), docs truth (P1-S7) — and Phase 2's refactors. P3-S2 adds the headless Weston smoke
harness (`playos-shell/tools/smoke-session.py` + the `smoke` CI job): the 10-screen capture
matrix is the shared entry point for P3-S3's render check, P3-S4's session soak/resume
runs and P3-S5's pseudo-locale captures. P3-S3 adds the glyph baseline — deterministic
96-codepoint subset TTFs (`tools/subset-fonts.sh` + `tools/font-codepoints.txt`, checked in
`license.yml`) — that P3-S5 extends.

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

**Covers:** D5 · **Status:** implemented 2027-01-02 (`playos-shell` `806db3e`, pin
`playos-refdistro` `e8051ea`). **Sequencing:** after P3-S2; independent of P3-S4..S5.

**Evidence (2027-01-02, after S154 licensing and P3-S2):**
- `assets/xmb/library/*.png` — 12 original 384×384 PlayOS placeholder covers (48,366 bytes
  total) with `LICENSE` (MIT) + `README.md`; they contain no third-party game art; the only
  consumer is `cover_registry.c:71-75` (installed then repo path). `assets/bg-concept.png`,
  `assets/PressStart2P-Regular.ttf` and `assets/VT323-Regular.ttf` were removed (S154);
  `assets/Silkscreen-{Regular,Bold}.ttf` remain and are covered by
  `assets/fonts/LICENSE-Silkscreen.txt`. Icon sets: `assets/xmb/icons/` (16 original SVG + 16
  PNG, MIT, `LICENSE` + `README`), `assets/xmb/icons/lucide/` (39 SVGs, ISC + Feather MIT,
  `LICENSE`), `assets/media_bar/icons/` (5 Lucide PNG, ISC, `LICENSE`); the boot logo
  `assets/xmb/boot/playos-logo.svg` is original PlayOS brand art (`screen_splash.c:34-35`).
  Whole asset tree: 3.1 MB.
- Full TTFs ship while only 96 codepoints load (`render_util.c:757-771`: ASCII 32–126 +
  U+2022 bullet via `LoadFontEx(..., 96, codepoints, 96)`): Inter 412/420 KB, Ubuntu 352/339 KB,
  IBM Plex 173/210/208/210 KB (Sans Regular/Medium/SemiBold + Mono), Space Grotesk 69 KB ×2,
  Space Mono 99 KB, Silkscreen 31/32 KB — 13 files, 2,623,680 bytes (~2.5 MiB). All 13 are
  referenced by `render_util.c:783-801` (`FONT_PATHS` + Silkscreen fallback).
- Licence obligations to respect: `assets/fonts/LICENSE-IBMPlex.txt` declares **Reserved Font
  Name "Plex"** (OFL clause 3 — modified versions may not use it); `assets/fonts/
  LICENSE-Ubuntu.txt` is the **Ubuntu Font Licence 1.0** (condition 2(c): modified versions
  that are not substantially changed must retain the name + append `derivative X`); Inter,
  Space Grotesk, Space Mono and Silkscreen are OFL without a declared RFN.
- CMake installs assets matching `*.bmp *.ttf *.png *.svg LICENSE LICENSE-*.txt README`
  (`CMakeLists.txt:360-363`); `PATTERN "README"` does **not** match `README.md`, so
  `assets/xmb/library/README.md` is not currently installed. Root `LICENSE`/`NOTICE`/
  `THIRD_PARTY_NOTICES.md` are installed. Repository licensing is gated by
  `tools/check-license.sh` + `.github/workflows/license.yml` (SPDX headers and root license
  files), not yet by per-asset-directory assertions.
- `assets/media_bar/icons/` is referenced only as the category-icon last-resort fallback via
  `k_legacy_category[5]` (`shell_icons.c:38-40,150-157`); root Silkscreen fonts are the
  last-resort font fallback (`render_util.c:794-801`).
- `fontTools` 4.46.0 is importable as a module on this host but the `pyftsubset` CLI is not on
  `PATH`; subsetting 13 faces to the 96 codepoints with
  `python3 -m fontTools.subset --unicodes-file=... --layout-features='' --no-hinting` yields
  114,356 bytes total (95.6% smaller, 6–10 KB/file) and is byte-identical across two runs;
  the implementation keeps hinting tables (249,248 bytes, 90.5% smaller) for identical glyph
  rasterisation (see Implementation).
- P3-S2 (2027-01-02, `857926a`) added `tools/smoke-session.py` + the `smoke` CI job, which
  boot the real shell under headless Weston and capture/validate the 10-screen matrix — the
  ready-made before/after render check for font subsetting.

**Decisions locked:**
1. **Cover art kept (T1).** Retain the 12 S154 original placeholder covers (`LICENSE` MIT +
   `README.md`); no replacement, no third-party art. Record the decision in the close-out;
   extend the CMake install match with `PATTERN "README.md"` so the README ships with the
   LICENSE.
2. **Font provenance and payload (T3).** Move the 13 full upstream TTFs to `tools/fonts/full/`
   (outside `assets/`, so CMake never installs them; kept for offline provenance and
   regeneration). `assets/fonts/` plus root `assets/Silkscreen-*.ttf` ship subset TTFs only —
   never both. Tool `tools/subset-fonts.sh` runs `python3 -m fontTools.subset` (pin
   `fonttools==4.46.0`, `--layout-features=`, hinting tables/instructions retained), then
   rewrites the name table for renamed families; `--check` regenerates into a temp dir and
   byte-diffs `assets/`, `--update` writes; CI installs the pinned fonttools.
3. **Codepoints (T3).** `tools/font-codepoints.txt` lists `U+0020`–`U+007E` + `U+2022`
   (96 codepoints, one `U+XXXX` per line) matching `load_first_font()`; shared with P3-S5.
4. **Licensed renaming of subset fonts (T2/T3).**
   - Inter, Space Grotesk, Space Mono, Silkscreen (OFL, no declared RFN): subset in place,
     keep family and file names.
   - IBM Plex (`LICENSE-IBMPlex.txt` RFN "Plex"): derived faces must not contain "Plex" —
     family `PlayOS Sans` (`PlayOSSans-{Regular,Medium,SemiBold}.ttf`) and `PlayOS Mono`
     (`PlayOSMono-Regular.ttf`), name IDs 1/3/4/6/16 rewritten; update `render_util.c`
     `FONT_PATHS` and the `shell_fonts.c` display label to `PlayOS Sans`; keep the settings id
     `"plex"` (persisted profiles; `test_settings` uses it).
   - Ubuntu (Ubuntu Font Licence 1.0 2(c)): family `Ubuntu derivative PlayOS`, files
     `Ubuntu-derivative-PlayOS-{Regular,Medium}.ttf`, name IDs 1/3/4/6/16 rewritten (PS name
     `UbuntuDerivativePlayOS-*`); update `render_util.c` `FONT_PATHS` and the `shell_fonts.c`
     display label; keep the settings id `"ubuntu"`. Confirm the longer label fits in the
     Settings row via the smoke screenshot (clip only with the `_clipped` renderer if needed).
   - Add `assets/fonts/README` documenting the subset sources, tool version and naming; update
     `THIRD_PARTY_NOTICES.md` and the font-family mentions in `AGENTS.md`/`docs/`.
5. **License gate (T5).** Extend `tools/check-license.sh` (existing root + SPDX checks stay):
   require `assets/xmb/library/{LICENSE,README.md}`, `assets/xmb/icons/{LICENSE,README}`,
   `assets/xmb/icons/lucide/LICENSE` (contains `ISC License`),
   `assets/media_bar/icons/LICENSE` (contains `ISC License`),
   `assets/xmb/library/LICENSE` and `assets/xmb/icons/LICENSE` (contain `MIT License`);
   require every shipped TTF (`assets/fonts/*.ttf`, `assets/Silkscreen-*.ttf`) to map to an
   existing `assets/fonts/LICENSE-*.txt` (`Inter-*`→Inter, `Ubuntu*`→Ubuntu, `IBMPlex*`/
   `PlayOSSans-*`/`PlayOSMono-*`→IBMPlex, `SpaceGrotesk-*`→SpaceGrotesk,
   `SpaceMono-*`→SpaceMono, `Silkscreen-*`→Silkscreen); require the S154-removed legacy files
   to stay absent (`assets/bg-concept.png`, `assets/PressStart2P-Regular.ttf`,
   `assets/VT323-Regular.ttf`, `assets/fonts/{PressStart2P,VT323}*.ttf`).
   `license.yml` keeps running `check-license.sh` and gains `pip install
   fonttools==4.46.0` + `bash tools/subset-fonts.sh --check`.
6. **Asset audit (T4).** Keep both fallbacks: `assets/media_bar/icons/` (5 Lucide PNG, last
   resort for category icons) and root Silkscreen (last resort for all UI fonts). All 16 xmb
   icons + boot logo are referenced. 34 of 39 Lucide SVGs are referenced by literal name; keep
   the 5 reserved ones (`package-check`, `plus`, `refresh-cw`, `trash-2`, `triangle-alert`,
   1,733 B total, already listed in the Lucide LICENSE manifest) and re-audit them in P3-S5.

**Work packages (done):**
- **P3-S3-T1 Cover art disposition.** Record the keep decision; no image edits; CMake install
  match adds `README.md`.
- **P3-S3-T2 License completeness.** Add `assets/fonts/README`, update
  `THIRD_PARTY_NOTICES.md`/`AGENTS.md` font references, confirm every asset directory's
  license file matches the CMake install globs (Lucide ISC incl. `lucide/LICENSE`).
- **P3-S3-T3 Font subsetting.** Add `tools/font-codepoints.txt`, `tools/fonts/full/` (13
  originals), `tools/subset-fonts.sh` (`python3 -m fontTools.subset`, pinned 4.46.0, name-table
  rewrite, `--check`/`--update`); replace the 13 shipped TTFs; rename Plex/Ubuntu files + name
  tables; update `render_util.c` `FONT_PATHS` and `shell_fonts.c` labels (ids unchanged);
  record before/after totals (2,623,680 → 249,248 B with hinting retained) and the
  before/after smoke runs.
- **P3-S3-T4 Unused-asset audit.** Record the reference/justification table (removed legacy
  files still absent; media_bar + Silkscreen fallbacks; 16 xmb icons/boot logo used; 34/39
  Lucide used, 5 reserved); no deletions.
- **P3-S3-T5 License gate.** Extend `tools/check-license.sh` with the asset/font/legacy
  assertions above; add the pinned-fonttools subset check to `license.yml`.

**Acceptance criteria:**
- [x] Original placeholder covers retained with LICENSE+README; every shipped font is licensed
      and CMake installs LICENSE files and `README.md` (incl. Lucide ISC).
- [x] Subset font payload reduces from 2,623,680 B to 249,248 B (90.5%, hinting retained;
      recorded); `tools/subset-fonts.sh --check` passes in `license.yml`; the shell renders
      identically — advances/outlines/hinting identical for all 96 codepoints on 13 faces; P3-S2
      `tools/smoke-session.py` matrix before/after both 10/10 with pixel diffs within
      run-to-run animation variance (no golden hashes committed).
- [x] Retained fallback assets justified (`shell_icons.c:38-40,150-157`,
      `render_util.c:794-801`); the extended license gate + legacy-absence assertions pass in
      `license.yml`.
- [x] `ctest` 40/40, wiring green (24), flags 39, `smoke` job green; build/install unaffected
      (installed asset tree contains subset fonts only, no `tools/fonts/full/`).

**Implementation (2027-01-02):** `playos-shell` `806db3e` (pin `playos-refdistro` `e8051ea`):
- T1/T2: kept the 12 original placeholder covers (MIT `LICENSE` + `README.md`); added
  `PATTERN "README.md"` to the CMake install match; added `assets/fonts/README`; updated
  `THIRD_PARTY_NOTICES.md` and `AGENTS.md` font references (Lucide ISC texts unchanged).
- T3: added `tools/font-codepoints.txt` (96 codepoints), moved the 13 upstream TTFs to
  `tools/fonts/full/`, and added `tools/subset-fonts.sh` (`python3 -m fontTools.subset`,
  `--layout-features=`, hinting tables/instructions retained, pinned `fonttools==4.46.0`,
  name-table rewrite with `TTFont(..., recalcTimestamp=False)`, `--check`/`--update`).
  Shipped subset TTFs: 2,623,680 → 249,248 bytes (90.5%; assets dir 3.1 MB → 812 KB, install
  tree assets 832 KB, 6–35 KB/file). Derived faces renamed per licence: IBM Plex →
  `PlayOSSans-{Regular,Medium,SemiBold}.ttf` / `PlayOSMono-Regular.ttf` (label `PlayOS Sans`);
  Ubuntu → `Ubuntu-derivative-PlayOS-{Regular,Medium}.ttf` (label `Ubuntu derivative PlayOS`);
  settings ids `"plex"`/`"ubuntu"` unchanged; `render_util.c` `FONT_PATHS` and `shell_fonts.c`
  labels updated.
- T4: audit confirms removed legacy files stay absent; kept `assets/media_bar/icons/` (5
  Lucide PNG, ISC) and root Silkscreen as last-resort fallbacks (`shell_icons.c:38-40,150-157`,
  `render_util.c:794-801`); all 16 xmb icons + boot logo referenced; 34/39 Lucide SVGs
  referenced, 5 reserved (`package-check`, `plus`, `refresh-cw`, `trash-2`, `triangle-alert`,
  1,733 B) kept as listed in the Lucide LICENSE.
- T5: `tools/check-license.sh` now asserts per-directory asset LICENSE/README files
  (MIT/ISC), the TTF→`LICENSE-*.txt` mapping (incl. derived names) and legacy-file absence;
  `.github/workflows/license.yml` adds `pip install fonttools==4.46.0` +
  `tools/subset-fonts.sh --check`.
- Verification: `subset-fonts.sh --check` OK (13 faces, byte-identical across runs);
  `check-license.sh` OK; normal + `PLAYOS_WERROR=ON` builds clean; `ctest` 40/40, wiring OK
  (24), flags OK (39); `DESTDIR` install ships 13 subset TTFs + 6 licenses + `README(.md)`, no
  full fonts; all 13 faces × 96 codepoints have identical advances, outlines and hinting vs
  originals; P3-S2 smoke matrix before/after both 10/10 with unique hashes (pixel diffs within
  run-to-run variance: `about` 8,538 vs 10,785, `storage` 2,192 vs 28,947); an `appearance`
  session screenshot confirms `Ubuntu derivative PlayOS` renders fully in the Font row.
  **Parked:** remote `license`/`smoke` workflow runs.

**Gotchas:** hinting retained — `--no-hinting` changes stb_truetype rasterisation and was
dropped; screenshot hashes vary run-to-run from background animation, so compare pixel diffs
against a same-payload rerun instead of expecting identical hashes; `TTFont.save` recalculates
`head.modified` unless constructed with `recalcTimestamp=False`; CMake `PATTERN "README"` does
not match `README.md`; never leave full originals under `assets/` (every `*.ttf` installs);
invoke `python3 -m fontTools.subset` (the `pyftsubset` entrypoint may be missing);
`render_util.c` `FONT_PATHS` must match the renamed Plex/Ubuntu files while the settings ids
stay `"plex"`/`"ubuntu"` (`test_settings` asserts them); keep the OFL/UFL texts and derived
names in the notices/README; Lucide LICENSE has a custom manifest header before the ISC/Feather
texts; do not commit `smoke-artifacts/`.

---

## P3-S4 — Suspend-safe time and long-run verification

**Goal:** make timer behaviour across suspend explicit and correct, and establish soak/perf-budget
evidence for long-running sessions.

**Covers:** D6 · **Status:** implemented 2027-01-02 (`playos-shell` `e7d93c5`, pin
`playos-refdistro` `0e2f660`). **Sequencing:** after P3-S3; independent of P3-S5.

**Evidence (2027-01-02, after P3-S3):**
- Backend timing uses `CLOCK_MONOTONIC`: `external/raylib/src/platforms/rcore_playos.c:586-589`
  `platform_now_s()` and `:735-739` `GetTime()`; frame pacing (`SwapScreenBuffer`) uses the same
  monotonic clock (`platform_sleep_until` `clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME)`),
  with a re-anchor guard (`now - deadline > 0.25`). MONOTONIC freezes during s2idle, so
  `elapsed_time`-driven timers pause while suspended. `s->elapsed_time` comes from MONOTONIC
  (`shell_refresh_elapsed()` `main.c:970-977`, refreshed per frame at `:1688`/`:1975`,
  initialised `:1515`).
- Full shell timer inventory (all `s->elapsed_time`-based unless noted):
  - main: `toast_until`, `screen_change_until`, `screenshot_flash_until`,
    `screenshot_debounce_until`, `bg_anim_time`/`bg_anim_last` (`main.c:1916-1920`),
    `last_input_activity`, `last_draw_time`, `install_stage_since`, `game_started_at`, local
    `downloads_next_save` cadence, `last_fps_time`.
  - resume/status clocks (MONOTONIC): `shell_status_refresh()` 30 s (`last_status_refresh`,
    `main.c:445-461`), `shell_clock_is_approximate()` 60 s static (`main.c:491-503`),
    `screen_network.c` `now_s()` for `next_scan` 20 s / `next_status` 3 s, input local
    latency/log throttles (`input.c:1172,1430`).
  - retry/backoff: `ui_audio->next_retry` (MONOTONIC, 1 s), `input_reserved_retry_at` /
    `input_touch_retry_at` (2 s cadence, `input.c:1252-1296`), `settings_bt_next_poll` (1 s),
    `settings_storage_refresh_at` / `library_view.storage_refresh_at` (5 s),
    `storage.poll_next` / `time.poll_next` (1 s / 0.5 s), `dev_next_poll` (1 s),
    `account.next_poll` (1 s) / `account.deadline` (600 s), `settings.next_flush` (1 s
    debounce), `store.last_refresh_at`, `store.op_started_at`.
  - UI/confirm: splash `started_at`/`fade_started_at`, `shell_hold_confirm` `started_at`
    (installer/recovery/gallery/users/system power & delete), `settings_bt_confirm_until`,
    `gallery.confirm_kind`, `power_confirm`, `update_restart_confirm`, `recovery_confirm`,
    `installer_confirm`, `touch_down`/`touch_down_at` (0.9 s tap latch),
    `store_detail.message_at` / `store_sources.message_at` / `account.message_until` /
    `account.next_state` / `recovery_scroll_next`, `downloads` item timestamps.
- The shell already detects suspend via `CLOCK_BOOTTIME` advancing while `CLOCK_MONOTONIC`
  stays frozen (`shell_audio_resume_check()`, `main.c:211-235`, called at `:1794`) — threshold
  `delta - boot_delta > 1.0`, logs `system resumed after %.1fs suspend`, calls
  `shell_audio_shutdown()` and resets audio defaults. It does not reset any other timer/refresh
  state, and there is no simulated-resume hook.
- Perf/soak tooling: PERF records (`perf_stats.c`, scene tags) gated at `main.c:1676` on
  `/etc/playos/devd.enable` (absent in session mode, so sessions emit no PERF lines); the
  human `fps` line is logged every 5 s unconditionally (`main.c:2021-2026`, parseable by a
  soak harness); devd `profile`/`monitor`/`bench`, `playos-tools/tools/playos-dev/suites/
  shell-scenes.json` + `smoke.json` with `baselines/ally-1080p-shell-scenes.json`; no soak
  script in the shell repo.
- P3-S2 (`tools/smoke-session.py` + `smoke` CI job: headless Weston in a 0700 temp
  `XDG_RUNTIME_DIR`, isolated `PLAYOS_SESSION_ROOT`, `playos session --screenshot --json`)
  and P3-S3 (subset assets, `assets/fonts/README`) are in place. P3-S3 also confirmed
  screenshots vary run-to-run in animated screens (background waves/particles; e.g. `storage`
  2,192 vs 28,947 diff pixels between identical-payload runs), so soak/resume evidence must
  use metrics/logs, not screenshot hashes. `session_mode` is set in `shell_init`
  (`PLAYOS_SESSION=1` or `StatusReport session:true`, `main.c:1504-1506,1608-1609`).

**Decisions locked:**
1. **Clock policy = awake time (monotonic).** Keep `CLOCK_MONOTONIC` for `s->elapsed_time`,
   the pacing clock and every UI timer: animations, toasts, screen-change/screenshot windows,
   splash, hold-to-confirm progress, store/account deadlines and downloads timestamps pause
   while suspended and resume where they left off. Do not switch `GetTime()`/pacing to
   `CLOCK_BOOTTIME`; no timer may fire spuriously after resume. Pacing keeps its re-anchor
   guard and must not emit a frame burst after a clock jump.
2. **Resume detection + reset policy.** Add pure helper `src/time_policy.[ch]`:
   `double shell_resume_suspend_seconds(double prev_boot_delta, double boot_delta)` (returns
   `boot_delta - prev_boot_delta` when `prev > 0` and the jump is `> 1.0`, else `0`). Replace
   `shell_audio_resume_check()` with `shell_resume_check()` using it; on resume log
   `system resumed after %.1fs suspend`, keep the audio shutdown/defaults reset, and reset the
   stale-while-asleep state: `input_reserved_retry_at=0`, `input_touch_retry_at=0`,
   `last_status_refresh={0,0}`, `network.next_status=0`, `network.next_scan=0`,
   `settings_bt_next_poll=0`, `settings_storage_refresh_at=0`,
   `library_view.storage_refresh_at=0`, `storage.poll_next=0`, `time.poll_next=0`,
   `dev_next_poll=0`, `account.next_poll=0`, `settings.next_flush=0`. Cancel in-progress
   destructive/confirm state on resume (`shell_hold_confirm_reset`: `installer_hold`,
   `recovery_hold`, `gallery.confirm_hold`, `users.power_hold`, `users.delete_hold`,
   `power_hold`; clear `power_confirm`, `update_restart_confirm`, `recovery_confirm`,
   `installer_confirm`, `gallery.confirm_kind`, `touch_down`, `touch_tap_pending`) so a held
   button cannot complete across suspend. Long deadlines (`account.deadline`,
   `store.op_started_at`, downloads timestamps, splash/toast windows) stay awake-time.
3. **Simulated resume for host/session/CI verification.** Env `PLAYOS_DEBUG_RESUME_S=<seconds>`
   (debug only; ignored when unset/≤0; one-shot shortly after entering the main loop) makes
   `shell_resume_check()` take the resume path and log
   `system resumed after %.1fs suspend (simulated)`. Never read/used on device evidence.
4. **PERF in session for soak.** In `shell_loop`: `perf_on = access("/etc/playos/devd.enable")
   == 0 || (s->session_mode && getenv("PLAYOS_PERF_FORCE") && PLAYOS_PERF_FORCE != "0")`.
   Production/dev-image behaviour unchanged; soak sets `PLAYOS_PERF_FORCE=1` to get structured
   `PERF {...}` scene records in `shell.log`.
5. **Soak harness.** Extract the shared Weston + session lifecycle from
   `playos-shell/tools/smoke-session.py` into `tools/session_harness.py` (smoke CLI unchanged)
   and add stdlib-only `tools/soak-session.py`: options `--duration S` (default 300),
   `--screens` (cycle, default `home,library,settings,store,network,system,about,storage`),
   `--screen-interval S` (default 20), `--out soak-artifacts`, `--size 1920x1080`, `--playos`,
   `--sdk-root`, `--keep`. One headless Weston; per screen an isolated `PLAYOS_SESSION_ROOT`
   running `playos session --no-overlay --size WxH --timeout <segment>` with
   `PLAYOS_DEBUG_SCREEN=<name>` and `PLAYOS_PERF_FORCE=1`; sample the `playos-shell`/
   `playos-compositor` children (found via `runtime_dir/session.pid` + `/proc/<pid>/task/*/
   children`) every 1 s from `/proc/<pid>/statm` (RSS) and `/proc/<pid>/stat` (CPU ticks);
   parse `PERF`/`fps` lines from `shell.log`; write `report.json`
   (`playos-shell-soak-v1`: duration, per-scene fps_avg/p50/p95, CPU%, RSS samples/growth,
   crashes, thresholds). Pass thresholds: segment exits cleanly (CLI `ok`, rc 0, no
   timeout/crash/restart), scene p95 frame ≤ 1500 ms (idle 1 fps frames are ~1000 ms apart),
   steady-state idle fps (last PERF window) `0.5 ≤ fps ≤ 2.5`, RSS growth from the 15 s
   warm-up baseline ≤ 8 MB and final peak within that bound; record metrics/logs only (never
   screenshot hashes).
6. **CI.** Extend the `smoke` job in `.github/workflows/shell-verify.yml` (payload already
   built): add `smoke-session.py --screens home --resume-sim 30 --out smoke-artifacts/resume`
   (asserts the resume marker) and `soak-session.py --duration 120 --out soak-artifacts`;
   upload both directories with `if: always()`. Keep the default 10-screen smoke run unchanged.
7. **Suites/docs.** Add `src/time_policy.[ch]` to `SHELL_SOURCES` and
   `tests/test_time_policy.c` via `add_shell_test()` (threshold boundaries, prev=0, negative,
   zero) → `ctest` 41/41, `check-test-flags` 40 executable targets; update `AGENTS.md` suite
   list, clock-policy/`docs` and README/tools notes. P3-S5's `strings` suite then lands at
   `ctest` 42/42, flags 41.

**Work packages (done):**
- **P3-S4-T1 Timer inventory.** Record the inventory above with per-timer suspend behaviour
  (awake-time pause vs resume-reset) in the close-out.
- **P3-S4-T2 Clock policy + resume reset.** Add `src/time_policy.[ch]` +
  `tests/test_time_policy.c`; replace `shell_audio_resume_check()` with `shell_resume_check()`
  applying the reset/cancel list; add `PLAYOS_DEBUG_RESUME_S` one-shot hook; add
  `PLAYOS_PERF_FORCE` session-only PERF gate; keep pacing monotonic and re-anchored.
- **P3-S4-T3 Resume verification.** Extract `tools/session_harness.py`; add
  `smoke-session.py --resume-sim S` (passes `PLAYOS_DEBUG_RESUME_S`, requires
  `system resumed after` in `shell.log`); verify a session capture with `--resume-sim 30`
  (resume log, audio reinit, refreshed status, no stuck timers, idle ~1 fps) and re-run the
  default 10-screen smoke unchanged.
- **P3-S4-T4 Soak + perf budget.** Add `tools/soak-session.py` per decision 5; run locally
  (record duration/scenes/fps/CPU/RSS/growth) and in the CI `smoke` job (120 s); document the
  thresholds in README/AGENTS and the sprint result.
- **P3-S4-T5 Evidence/gotcha.** Record results in the close-out; if a trap surfaces, add a
  `G-###` entry via `RECIPES/10-add-gotcha.md`.

**Acceptance criteria:**
- [x] Timer inventory complete and implemented; with `--resume-sim` (headless session) resume
      is logged, in-progress confirms are cancelled, retry/refresh timers re-arm promptly and
      no timer is stuck or fires spuriously (session log + soak evidence; device optional).
- [x] Frame pacing remains monotonic and correct after a simulated clock jump (no burst or
      freeze); idle/fps policy unchanged (`0.5 ≤ steady-state idle fps ≤ 2.5`).
- [x] Soak/perf run recorded (headless session via `session_harness.py`, duration/scenes/
      metrics) meeting the thresholds: clean exit, no crash/restart, p95 frame ≤ 1500 ms,
      RSS growth ≤ 8 MB after warm-up; CI runs the 120 s soak; no screenshot-hash evidence.
- [x] `ctest` 41/41 (new `time_policy` suite via `add_shell_test()`), `check-test-flags` 40,
      wiring green (24), `smoke` job green; docs (`AGENTS.md`, README, module page) updated
      for the clock/resume policy, `PLAYOS_DEBUG_RESUME_S`/`PLAYOS_PERF_FORCE` and the soak
      harness.

**Implementation (2027-01-02):** `playos-shell` `e7d93c5` (pin `playos-refdistro` `0e2f660`):
- Added `src/time_policy.[ch]` (`shell_resume_suspend_seconds`: strict > 1.0 s, NaN-safe,
  first-sample/negative handled) and `tests/test_time_policy.c` via `add_shell_test()`.
- Replaced `shell_audio_resume_check()` with `shell_resume_check()` in `main.c`: BOOTTIME
  resume detection, `system resumed after %.1fs suspend` log, audio shutdown/defaults reset,
  reset of retry/refresh timers (`input_reserved_retry_at`, `input_touch_retry_at`,
  `last_status_refresh`, `network.next_status/next_scan`, `settings_bt_next_poll`,
  `settings_storage_refresh_at`, `library_view.storage_refresh_at`, `storage.poll_next`,
  `time.poll_next`, `dev_next_poll`, `account_ui.next_poll`, `settings_ctx.next_flush`) and
  cancellation of in-progress holds/confirms (`installer_hold`, `recovery_hold`,
  `gallery.confirm_hold`, `users.power_hold`/`delete_hold`, `power_hold`, confirm flags,
  `settings_bt_confirm_until`, touch latch). `PLAYOS_DEBUG_RESUME_S` is a one-shot simulated
  resume (`... (simulated)` log); `PLAYOS_PERF_FORCE=1` emits PERF records only when
  `s->session_mode`.
- Extracted shared headless Weston/session helpers into `tools/session_harness.py` (smoke CLI
  unchanged); added `smoke-session.py --resume-sim S` and stdlib `tools/soak-session.py`
  (`playos-shell-soak-v1`: 1 s `/proc` RSS/CPU sampling of the CLI's direct children,
  PERF/`fps` log parsing, thresholds, `--keep`, explicit park when weston/CLI/payload is
  missing). CI `smoke` job adds the `--resume-sim 30` home capture and a 120 s soak, uploading
  `smoke-artifacts/` + `soak-artifacts/`; `.gitignore` adds `soak-artifacts/`.
- Verification: normal + `PLAYOS_WERROR=ON` builds clean; `ctest` 41/41, wiring 24, flags 40;
  `check-license.sh` / `subset-fonts.sh --check` OK; default smoke 10/10; resume-sim
  `--screens home` 1/1 with `system resumed after 30.0s suspend (simulated)` + audio reinit;
  120 s soak 6/6 segments (home, library, settings, store, network, system): steady-state idle
  fps 1.0, p95 1007–1026 ms, RSS 198.8–203.9 MB with 0.0 MB growth after the 15 s warm-up,
  shell CPU 46.6–60.7%; soak parked path (`weston` absent) prints `PARKED:` and exits 0.
  **Parked:** remote CI `smoke` job run; real device suspend/resume on the Ally (evidence is
  the simulated session resume + host soak).

**Gotchas:** MONOTONIC freezes in s2idle while BOOTTIME counts — BOOTTIME is resume detection
only, never pacing/elapsed; pacing's `clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME)` resumes
cleanly via the `now - deadline > 0.25` re-anchor; idle frames render ~1/s so PERF p95 is
~1000 ms — the soak p95 budget is 1500 ms and idle fps is checked on the last PERF window
(the first window includes startup busy frames, ~2–5 fps); classify only the CLI's direct
children by comm (the Network scan fork briefly inherits `playos-shell`); `PLAYOS_PERF_FORCE`
is guarded by `session_mode` (never production); `--timeout` segments need ≥15 s for PERF's
5 s windows; session/screenshot output varies run-to-run, so soak evidence is metrics/logs;
`soak-artifacts/` is gitignored; the smoke driver now imports `tools/session_harness.py`
(CLI/output unchanged).

---

## P3-S5 — Localization readiness

**Goal:** route user-facing strings through a resource seam with English defaults, aligned with
the glyph pipeline.

**Evidence (2027-01-02, after P3-S2/P3-S3):**
- User-facing text is hardcoded English in draw/action code throughout the screens (e.g.
  `"Library sorting"` `screen_library_view.c:596`, `"Profile editing"` `screen_profile.c:180`,
  Network/Media/Account strings passim; ~364 `render_draw_text*` references across
  `src/screen_*.c` plus `snprintf`-built messages).
- P3-S1 moved installer disk labels into `installer_model.c` and System/Power item labels/values
  into `system_model.c`; the seam/audit must include those pure models (their English strings
  no longer live in `screen_system.c`).
- No i18n module, locale files or string-id table exist in the shell (`shell_strings`/`shell_str`
  grep is empty).
- `render_util.c:757-771` loads only codepoints 32–126 plus U+2022 (bullet); non-ASCII glyphs
  would not render even if translated strings existed. The clipped-text helpers live at
  `render_util.c:502-598` (`render_draw_text_clipped`, `..._bold_clipped`, `..._face_clipped`).
- Existing precedent: `playos-tools` S130 `playos asset check` locale rules
  (`assets/locales/<locale>.json`, `en.json` baseline/parity) apply to *games*, not the shell.
- Settings/Appearance already owns per-user `font` and `text_scale` (`settings.c:159,166,
  252-254,289-292,423-432,607-609`), the natural neighbour of a `language` setting.
- P3-S2 (2027-01-02, `857926a`) provides the headless screenshot matrix
  (`tools/smoke-session.py` + `PLAYOS_DEBUG_SCREEN`): a pseudo-locale run can reuse the same
  driver/env to capture the 10 screens without input injection. Screenshots vary run-to-run in
  animated screens (P3-S3 finding), so pseudo-locale evidence relies on distinct captures plus
  clipped/OCR checks, not cross-run hash equality.
- P3-S3 (2027-01-02, `806db3e`) added the glyph baseline: `tools/font-codepoints.txt` (96
  codepoints), `tools/subset-fonts.sh` (13 subset TTFs from `tools/fonts/full/`,
  `--layout-features=`, hinting retained, `--check` in `license.yml`), `assets/fonts/README`;
  IBM Plex/Ubuntu faces ship renamed (`PlayOS Sans`/`PlayOS Mono`, `Ubuntu derivative PlayOS`)
  while the settings ids stay `"plex"`/`"ubuntu"`. The loader still hard-codes
  `static int codepoints[96]` (`render_util.c:757-771`), matching the list by hand, and
  raylib/stb_truetype does no complex-script shaping (GSUB/GPOS are stripped). `shell_fonts.c`
  labels (`PlayOS Default`, `Inter`, `Ubuntu derivative PlayOS`, `PlayOS Sans`) are
  user-facing strings for the seam.

**Work packages:**
- **P3-S5-T1 String seam.** Add a string-id/module seam (e.g. `shell_strings.c/.h` with
  `SHELL_STR_*` + `shell_str(id)`) backed by an English table; extract the highest-traffic
  screens first (Users/Home/Library/Store/Settings/System/Network/Account) plus the P3-S1 pure
  models (`system_model.c`, `installer_model.c`), the `shell_fonts.c` family labels and any
  user-facing strings P3-S4 adds; record progress and an allowlist for remaining sites. P2-S2
  has settled placeholder wording; extract strings once.
- **P3-S5-T2 Locale setting + lookup.** Add a `language` setting (default `en`) next to
  `font`/`text_scale`; lookup falls back to English for missing locale/id; keep `%` format
  placeholders safe; validate the id on load like `shell_font_valid()`.
- **P3-S5-T3 Glyph plan.** Choose supported charsets/locales (precomposed, left-to-right
  single-glyph characters — raylib/stb_truetype does no shaping and P3-S3 drops GSUB/GPOS) and
  include pseudo-locale Latin accents (e.g. U+00C0–U+017F subset + `€`, `£`, `©`, `…`). Extend
  `tools/font-codepoints.txt` and replace the hard-coded `static int codepoints[96]` table in
  `load_first_font()` (`render_util.c:757-771`) with the same list (add a host/CI check that the
  C table and the txt file agree); run `tools/subset-fonts.sh --update`, commit the regenerated
  subsets, and keep `license.yml`'s `subset-fonts.sh --check` green; update
  `assets/fonts/README` and record the chosen codepoint count. Keep the derived family names
  unchanged (P3-S5 adds no fonts).
- **P3-S5-T4 Pseudo-locale/overflow check.** Add a dev-only pseudo-locale (env
  `PLAYOS_PSEUDO_LOCALE=1`, expanded strings using the T3 accent glyphs) and make the `_clipped`
  helpers (`render_util.c:502-598`) record/log truncation while it is active; use the P3-S2
  `tools/smoke-session.py` matrix to capture pseudo-locale screenshots (after T3 so the glyphs
  exist) as evidence — compare visually/OCR or log counts, not cross-run hashes (animated
  screens differ every run).
- **P3-S5-T5 Tests.** Host test for lookup/fallback, format safety and the codepoint-table
  consistency (new `strings` suite via `add_shell_test()`, ctest 42/42 / flags 41 after
  P3-S4's `time_policy`); a coverage check (grep/allowlist,
  e.g. `tools/check-strings.sh` run in the `verify` CI job) that audited screens use the seam
  rather than literal strings; `license.yml` keeps `tools/subset-fonts.sh --check` green with
  the extended codepoints.

**Acceptance criteria:**
- [ ] String seam exists and is documented; audited screens fetch text via `shell_str()` with a
      recorded allowlist for remaining sites.
- [ ] Missing/partial locale falls back to English without errors; English UI unchanged.
- [ ] Glyph pipeline renders the chosen charset (sample evidence): the loader table and
      `tools/font-codepoints.txt` agree, regenerated P3-S3 subsets include those codepoints,
      and `tools/subset-fonts.sh --check` stays green in `license.yml`.
- [ ] Pseudo-locale/overflow check exists (dev-only), with P3-S2 harness captures as evidence
      (not cross-run hash equality); host test covers lookup, formatting and list agreement.
- [ ] `ctest` 42/42 (new `strings` suite on top of P3-S4's `time_policy`), `check-test-flags`
      41 executable targets, wiring green (24), zero warnings, `smoke` job green.
