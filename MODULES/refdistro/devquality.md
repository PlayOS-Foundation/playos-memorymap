# playos-refdistro — development quality

> **scope** quality assessment of `playos-refdistro`'s in-repo C: grades, strengths, weaknesses,
> patterns · **last-verified** 2026-12-24 · **source of truth** the review in
> [`CODE-REVIEW.md`](../../CODE-REVIEW.md), claims re-read in `playos-refdistro/src/` ·
> **cost** ~1.5k tokens

Assessment from the 2026-11-12 read-only review; grades are judgement, the evidence columns are
what matter. The 2026-12-24 pass added `playos-devd`, `playos-update-fetch` and `playos-boot`
(not covered by the original grades) and confirmed committed host tests now exist in
`src/playos-boot/tests`, `src/playos-net/tests/host` and `src/playos-devd/tests` (the "zero
committed tests" row below is superseded; the four originally reviewed programs still lack
ctest).

## Grades

| Dimension | Grade | Why |
|---|---|---|
| Structure / layering | B+ | install engine is a clean shared library driving 3 front-ends; device/IPC/JSON discovery copy-pasted |
| Readability | A− | strong comments, SPDX headers, tidy naming; only overlay's hardcoded pixel arithmetic reads poorly |
| Error handling / robustness | B+ | `run_cmd` captures bounded child diagnostics, errors threaded end-to-end; a few fsync/short-write gaps + one `fprintf` |
| Resource management | B+ | steady-state loops leak-free, process-lifetime leaks documented; recovery renderer mallocs per glyph/frame |
| Consistency vs conventions | C+ | one-global-state, fractions-not-pixels, `-Wall -Wextra` all broken in places; no `playos__` symbols |
| Testability / tests | C | headless auto mode + screen-less worker are genuine seams; originally zero tests, now `playos-boot`/`playos-net`/`playos-devd` have host tests while installer/overlay/recovery still have none |
| Documentation of non-obvious behaviour | A− | why is written down (BGR/RGB swap, first-poll discard, headless fdisk); only repo `AGENTS.md` stale |
| **Overall** | **B** | deliberate and well-documented, undermined by copy-paste, unenforced flags and no tests |

## Strengths

- `install_lib.c:99-141` — the destructive step sequence is a `switch(step_index)` engine taking a
  caller context; shared by the GUI, the screen-less worker and headless auto mode.
- `format.c:45-105` — `run_cmd` captures child stdout/stderr into a bounded 384-byte buffer with a
  clean pipe/fork/waitpid + drain, so a failed `mkfs`/`wipefs` names its cause.
- `wpa_bridge.c` + `profiles.c:60-88` — the raw `wpa_ctrl` text protocol is isolated behind one
  file; profile writes use atomic temp+rename+fsync.
- `recovery/main.c` — self-contained GL-free `wl_shm` client, single `struct recovery`, every
  Wayland listener slot filled, comment-driven (BGR swap `main.c:156-161`, first-poll discard).
- `src/playos-lvgl/CMakeLists.txt:31-37` — a SHA256 drift check refuses to build if the wrapper's
  `lv_conf.h` diverges from the vendored copy.

## Weaknesses (ranked worst-first)

1. Duplicated device discovery — `is_gamepad_device`/`find_gamepad` identical in
   `installer/main.c:111-176` and `overlay/main.c:241-306`; `TEST_BIT`/`NBITS`, `is_ignored_block_dev`,
   `read_int_file` each copy-pasted twice → every fix applied in two places, and they drift.
2. Parent-disk derived by stripping trailing digits, 3× — `installer/main.c:358-367`, `:407-416`,
   `:927-940`; `format.c:126-159` (`disk_name_of`) already does it correctly via sysfs but is not reused.
3. Hand-rolled JSON with unescaped untrusted bytes — `net/main.c:64-108` (`net_json_str`),
   `net/main.c:212`, `wpa_bridge.c:337` insert SSIDs (rogue-AP-controlled) raw into JSON and
   `SET_NETWORK … "…"`; a `"` or `\` in an SSID corrupts the frame/command.
4. `playos-net` builds without `-Wall -Wextra` — `src/playos-net/CMakeLists.txt` sets none, so the
   daemon parsing untrusted Wi-Fi input compiles silent (CODE-REVIEW C1 ✅).
5. File-scope globals break the one-mutable-state rule — `g_ui_font` (`installer/main.c:624`),
   `g_stop` (`net/main.c:42`), `flush_rects`/`last_key` (`src/playos-overlay/osk.c:64,128`),
   `last_hat_y` (`recovery/main.c:751`).
6. Mostly stylistic — hardcoded pixels `overlay/main.c:684-825` (`48`/`20`/`w/40`/`+28…+232`)
   instead of screen fractions; hot-path malloc `recovery/main.c:210` (`stbtt_GetCodepointBitmap`
   per glyph per frame) (CODE-REVIEW C5 ⚠).

## Patterns

- **Single global state struct** — followed by the four main programs, undermined by the file-scope
  globals in W5.
- **Callback/context dispatch** — the installer engine (`install_lib.c`) is the best example.
- **Dispatch-by-message-type switch** — `net/main.c:187-297` (`handle_request`).
- **Wayland listener structs** — recovery fills every slot (correct per root AGENTS.md gotcha);
  installer/overlay delegate to raylib's backend.
- **fork/exec helper + evdev polling loop** — repeated per component (the source of the duplication).
- **No `playos__` double-underscore symbols** — internals are `static` instead.

## Honest note

The most misleading thing is the repo's own `AGENTS.md`, which describes only the installer + overlay
as in-tree C. In reality `src/playos-net` (complete wpa_supplicant bridge daemon),
`src/playos-recovery` (complete GL-free Wayland client), and `src/playos-lvgl` (build-guarded
wrapper) are all committed C. It also says "Sprints 0-7", lists 7 packages (12 real), and describes
systemd/OpenRC units that don't exist (`playos-init` is PID 1). Read the `Makefile`, not that header.
