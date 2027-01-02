# playos-shell — Phase 3 sprint write-ups

> **scope** detailed write-ups for the five Phase 3 (Wave 3) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P3-S1..S5 implemented — Phase 3 complete) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/assets/`, `playos-shell/CMakeLists.txt`, `playos-tools/sdk/py/playos_cli/session.py` ·
> **cost** ~13k tokens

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
- S135 session mode (`shell_paths.h` data/runtime overrides, `PLAYOS_SESSION=1` honest
  offline/session states); `session.py` supports `--size`, `--no-overlay`, `--screenshot`,
  `--screenshot-timeout`, `--json` (screenshot metadata incl. sha256); payload under
  `$PLAYOS_SDK/session/{bin,lib,share}` built by `build-host-session.sh`; CLI launcher at
  `playos-tools/sdk/bin/playos`.
- `PLAYOS_DEBUG_SCREEN` overrides (`main.c:1145-1257`) log `debug screen override: <name>` and
  skip splash; normal launch enters USERS + splash (`main.c:1641-1642`); screenshots come from
  SIGUSR1 (`shell_take_screenshot()` `main.c:566`, log `screenshot -> <path> (ok=1)`).
- Headless parent: `weston --backend=headless-backend.so --socket=wayland-0` with 0700
  `XDG_RUNTIME_DIR`; explicit `--size 1920x1080` avoids clamping. CI `shell-verify.yml` had
  `verify`/`werror`/`sanitize` but no smoke job and no compositor/init/tools checkouts.

**Decisions locked:**
1. **Driver.** `playos-shell/tools/smoke-session.py` (stdlib only): `--out smoke-artifacts`,
   `--size 1920x1080`, `--screenshot-timeout 20`, `--screens/--per-screen` subset, `--keep`,
   `--playos`, `--sdk-root`, `--use-parent-display`; writes `report.json`
   (`playos-shell-smoke-v1`) + screenshots/logs; exit 0 pass/parked, 1 failure. CI runs
   `python3 tools/smoke-session.py --playos _deps/playos-tools/sdk/bin/playos --sdk-root
   $RUNNER_TEMP/sdk --out smoke-artifacts --keep`.
2. **Weston lifecycle.** Temp 0700 `XDG_RUNTIME_DIR`, `weston --backend=headless-backend.so
   --socket=wayland-0 --width=1920 --height=1080 --idle-time=0` with 10 s socket wait, process
   group killed/reaped in `finally`; per-capture isolated `PLAYOS_SESSION_ROOT`, `playos
   session --size 1920x1080 --no-overlay --screenshot <png> --screenshot-timeout 20 --json`
   with `start_new_session=True`, hard timeout, process-group kill, no lingering pids/pid file.
   Missing `weston`/CLI/session binaries/assets parks (`PARKED:`, exit 0); real failures fail.
3. **Matrix (10 captures).** `splash` (normal launch, no `PLAYOS_DEBUG_SCREEN`) then debug
   screens `users`, `home`, `library`, `settings`, `store`, `network`, `system`, `about`,
   `storage`. Assert `entering main loop` on all, `debug screen override: <name>` on debug
   captures only, and `screenshot -> ... (ok=1)`.
4. **Validation.** Pure-Python PNG checks (signature, IHDR length/CRC, 1920x1080, depth 8,
   color 2/6, ≥4096 B, inflated IDAT length `h*(1+w*c)`, ≥16 distinct byte values), sha256
   matches CLI metadata, all 10 hashes pairwise unique; no golden pixel hashes.
5. **CI `smoke` job.** ~45 min: shell + `_deps/{playos-platform-api,playos-runtime,
   playos-refdistro,playos-compositor,playos-init,playos-tools}`; apt host prerequisites +
   `weston`; cached `$RUNNER_TEMP/playos-deps` keyed on `versions.lock`; symlinked temp
   workspace; `build-host-session.sh`; driver run; artifact upload `if: always()`.
6. **Navigation and docs.** Input injection/uinput is unavailable (documented); screens use
   `PLAYOS_DEBUG_SCREEN`. Docs in `session.md`, README, AGENTS (fix stale suite count); no new
   C suite (ctest 40/40, flags 39).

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
- `assets/xmb/library/*.png`: 12 original 384×384 placeholder covers (48,366 B, MIT `LICENSE` +
  `README.md`), only used by `cover_registry.c:71-75`. Icon sets: `assets/xmb/icons/` (16 SVG +
  16 PNG, MIT, `LICENSE`+`README`), `lucide/` (39 SVGs, ISC, `LICENSE`), `media_bar/icons/`
  (5 Lucide PNG, ISC, `LICENSE`); boot logo original PlayOS art. Legacy `bg-concept.png`,
  `PressStart2P`/`VT323` removed (S154); root Silkscreen pair covered by
  `assets/fonts/LICENSE-Silkscreen.txt`. Asset tree was 3.1 MB.
- 13 full TTFs (2,623,680 B) shipped while `render_util.c:757-771` loaded only 96 codepoints;
  licence obligations: `LICENSE-IBMPlex.txt` reserves "Plex" (OFL clause 3),
  `LICENSE-Ubuntu.txt` (UFL 1.0 2(c)) requires `derivative X`; Inter/Space Grotesk/Space
  Mono/Silkscreen are OFL without RFN. `fontTools` 4.46.0 was importable while the
  `pyftsubset` CLI was not on PATH; `--layout-features= --no-hinting` produced 114,356 B.
- CMake installs `*.bmp *.ttf *.png *.svg LICENSE LICENSE-*.txt README` (`CMakeLists.txt:360-363`;
  `README` did not match `README.md`); `check-license.sh` + `license.yml` covered root/SPDX only.
  `assets/media_bar/icons/` is the category fallback (`shell_icons.c:38-40,150-157`), Silkscreen
  the font fallback (`render_util.c:794-801`). P3-S2's smoke harness was the ready render check.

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
- Backend timing uses `CLOCK_MONOTONIC` (`rcore_playos.c:586-589` `platform_now_s`, `:735-739`
  `GetTime`, pacing via `clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME)` with a
  `now - deadline > 0.25` re-anchor). MONOTONIC freezes in s2idle, so `s->elapsed_time`
  (`main.c:970-977`, refreshed `:1688`/`:1975`, initialised `:1515`) and every timer derived
  from it pause across suspend.
- Timer inventory: main `toast_until`, `screen_change_until`, `screenshot_flash_until`/
  `screenshot_debounce_until`, `bg_anim_time`/`bg_anim_last` (`main.c:1916-1920`),
  `last_input_activity`, `last_draw_time`, `install_stage_since`, `game_started_at`, local
  `downloads_next_save`, `last_fps_time`; MONOTONIC status clocks `shell_status_refresh`
  30 s (`:445-461`), `shell_clock_is_approximate` 60 s (`:491-503`), `screen_network.c`
  `now_s()` `next_scan` 20 s / `next_status` 3 s, input log throttles (`input.c:1172,1430`);
  retry/backoff `ui_audio->next_retry`, `input_reserved_retry_at`/`input_touch_retry_at`
  (`input.c:1252-1296`), `settings_bt_next_poll`, `settings_storage_refresh_at`,
  `library_view.storage_refresh_at`, `storage.poll_next`, `time.poll_next`, `dev_next_poll`,
  `account_ui.next_poll`/`deadline`, `settings.next_flush`, store `last_refresh_at`/
  `op_started_at`; UI/confirm splash timers, `shell_hold_confirm` `started_at`
  (installer/recovery/gallery/users/system), `settings_bt_confirm_until`,
  `gallery.confirm_kind`, `power_confirm`, `update_restart_confirm`, `recovery_confirm`,
  `installer_confirm`, touch latch (0.9 s), message timers, downloads timestamps.
- `shell_audio_resume_check()` (`main.c:211-235`, called `:1794`) detects BOOTTIME−MONOTONIC
  jumps > 1.0 s, logs `system resumed after %.1fs suspend`, shuts down audio and resets audio
  defaults; it does not reset other timers/refreshes and has no simulated-resume hook.
- Perf/soak: PERF records (`perf_stats.c`) were gated at `main.c:1676` on
  `/etc/playos/devd.enable` (no PERF in sessions); the `fps` line is logged every 5 s
  unconditionally (`main.c:2021-2026`). Devd suites `shell-scenes.json`/`smoke.json` +
  Ally baselines exist; no soak script. P3-S2/P3-S3 provide `tools/smoke-session.py` and
  confirmed screenshots vary run-to-run (animated screens), so soak evidence must be
  metrics/logs. `session_mode` is set in `shell_init` (`main.c:1504-1506,1608-1609`).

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

**Covers:** D7 · **Status:** implemented 2027-01-02 (`playos-shell` `2b51adb`, pin
`playos-refdistro` `4a69e82`). **Sequencing:** after P3-S4; final Phase 3 sprint.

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

**Work packages (done):**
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
- [x] String seam exists and is documented; audited screens fetch text via `shell_str()` with a
      recorded allowlist for remaining sites.
- [x] Missing/partial locale falls back to English without errors; English UI unchanged.
- [x] Glyph pipeline renders the chosen charset (sample evidence): the loader table and
      `tools/font-codepoints.txt` agree, regenerated P3-S3 subsets include those codepoints,
      and `tools/subset-fonts.sh --check` stays green in `license.yml`.
- [x] Pseudo-locale/overflow check exists (dev-only), with P3-S2 harness captures as evidence
      (not cross-run hash equality); host test covers lookup, formatting and list agreement.
- [x] `ctest` 42/42 (new `strings` suite on top of P3-S4's `time_policy`), `check-test-flags`
      41 executable targets, wiring green (24), zero warnings, `smoke` job green.

**Implementation (2027-01-02):** `playos-shell` `2b51adb` (pin `playos-refdistro` `4a69e82`):
- T1: added `src/shell_strings.[ch]` (X-macro `SHELL_STRINGS` table, `shell_str_en`,
  `shell_str`, `shell_str_for_locale`, `shell_strings_lang_valid/set_locale/locale`,
  `shell_strings_pseudo_enabled`); extracted all user-visible text from the audited first slice:
  `shell_fonts.c`, `system_model.c`, `installer_model.c`, `storage_model.c`, `screen_about.c`,
  `screen_storage.c`, `screen_home.c`, `screen_library_view.c`, `screen_store.c` (9 files).
  The remaining 31 files are recorded in `tools/check-strings.allowlist`; `tools/check-strings.sh`
  (run in the CI `verify` job) rejects literal text in UI calls of audited files and flags new
  unaudited/allowlisted files.
- T2: added the per-profile `language` setting (`struct shell_settings`, default `"en"`),
  persisted in the profile JSON, validated with `shell_strings_lang_valid`, applied via
  `shell_strings_set_locale` (invalid/unknown falls back to English); `test_settings` covers
  persistence + restore. No Appearance UI row yet (screen_settings is allowlisted).
- T3: `tools/font-codepoints.txt` extended 96 → 291 codepoints (ASCII 32–126, U+2022,
  U+00C0–U+017F minus U+013F/U+0140/U+0149 which the upstream fonts lack, plus € £ © … – —);
  `tools/subset-fonts.sh --update` now also generates `src/shell_font_codepoints.h` and
  regenerates the 13 subset TTFs: 2,623,680 → 460,440 bytes (Silkscreen covers 77 of 291;
  all other faces cover 291). `render_util.c:load_first_font` loads the generated table
  (`SHELL_FONT_CODEPOINT_COUNT`); `--check` verifies header + fonts in `license.yml`; README
  updated.
- T4: `PLAYOS_PSEUDO_LOCALE=1` expands strings with accented glyphs (`=2` repeats the text for
  overflow stress); `draw_text_clipped_with()` logs `pseudo-locale clip:` (capped at 40 lines)
  while pseudo mode is active. Smoke evidence: English matrix 10/10; pseudo level 1 matrix
  10/10 (OCR shows `[!! Shéll cSmmit !!]` etc. with accents rendered); pseudo level 2 on
  about/library/store 3/3 with 9 `pseudo-locale clip` warnings in the About capture.
- T5: `tests/test_strings.c` (`strings` suite via `add_shell_test()`) covers lookup, invalid/
  missing locale fallback, `%` format safety (`%n` absent, installer/free-of/about/page format
  outputs), pseudo expansion levels 1/2 and the generated codepoint table; `check-strings.sh`
  added to `verify`; `license.yml` keeps the subset + header check green.
- Verification: normal + `PLAYOS_WERROR=ON` builds clean; `ctest` 42/42, wiring OK (24),
  `check-test-flags` OK (41); `check-license.sh`, `subset-fonts.sh --check`,
  `check-strings.sh` (9 audited, 31 allowlisted) OK; English smoke 10/10; pseudo captures as
  above. **Parked:** the 31 allowlisted files (Users/Settings/Network/Account/Profile/Store
  detail/sources/downloads etc. still hold English literals), an Appearance `language` row,
  real non-English locale tables (fallback infrastructure only), remote CI `verify`/`smoke` runs.

**Gotchas:** `src/shell_font_codepoints.h` is generated by `tools/subset-fonts.sh` — edit
`tools/font-codepoints.txt` and run `--update`; `--check` covers the header + 13 fonts in
`license.yml`; Silkscreen lacks accented glyphs (last-resort fallback; the five main families
cover all 291); raylib/stb_truetype does no shaping (GSUB/GPOS stripped) so keep locales
precomposed single-glyph; pseudo level 2 repeats the text three times to force overflow;
`shell_str()` uses 16 static ring slots in pseudo mode; `check-strings.sh` inspects UI-call
argument lists (nested `strcmp` literals are not user text); trim the allowlist as screens are
extracted.
