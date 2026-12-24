# Code review — quality, structure, patterns

> **scope** every code-bearing module: structure, readability, error handling, resource
> management, consistency, testability, documentation · **last-verified** 2026-12-24 (counts and
> statuses refreshed; the grades/body remain the 2026-11-12 review) ·
> **method** read-only per-repo review against [`06-conventions.md`](06-conventions.md), followed by
> direct verification of every claim marked ✅ · **cost** ~4k tokens

> **2026-12-24 refresh.** Counts updated against the workspace trees: samples 15→19, shell host
> suites 11→21, tools tracked files 15→56. Re-checked statuses: C1 still open on platform-api,
> playos-net and 17 of 19 samples (only `gl-wsi-demo`/`vulkan-wsi-demo` set `-Wall -Wextra`);
> C2's shell duplicate JSON parsers were replaced by shared `json_util` and `xmb_ui`/`xmb_layout`
> (S68–S70); C3–C6 still present; C7 shell suites now 21, runtime gained a profile-wrapper test;
> ranked items 7 (COMP-01 per-output listeners, S40) and 9 (single transition helper, S70; S81/82
> transition animation reverted 2026-12-23) are resolved; items 1–6, 8, 10 remain open.

Grades are `A` (excellent) … `F` (actively harmful); `C` means "acceptable with known debt".
They are judgement, not measurement — the evidence column is what matters. Claims marked **✅** I
re-read in the source myself; **⚠** are reviewer judgement I did not independently confirm.

## Scorecard

| Module | Struct | Read | Errors | Resources | Conventions | Tests | Docs | Overall |
|---|---|---|---|---|---|---|---|---|
| [init](MODULES/init/index.md) | C | B | C | B | B− | B− | B | **B−** |
| [compositor](MODULES/compositor/index.md) | B | B | C+ | B− | C+ | C− | B | **B−** |
| [shell](MODULES/shell/index.md) | B− | B | B− | C+ | C | C− | B | **C+** |
| [platform-api](MODULES/platform-api/index.md) | C | B | C | B− | D | C | B | **C+** |
| [runtime](MODULES/runtime/index.md) | B | B | C | C | C | D | C | **C** |
| [refdistro](MODULES/refdistro/index.md) | B+ | A− | B+ | B+ | C+ | C | A− | **B** |
| [samples](MODULES/samples/index.md) | B | B+ | C | A− | C | D | B | **B−** |
| [tools](MODULES/tools/index.md) | B | A | B | A | C | D | B | **B** |

The shape is consistent across the workspace: **readable, well-commented code with disciplined
resource handling, undermined by conventions that the build does not enforce and by copy-paste
that has already diverged.** Nothing here is badly written. Several things are confidently wrong.

Each module now has its own pages under `MODULES/<module>/`: `architecture.md` (internals, state
machines, seams), `devquality.md` (the grades below, in full) and `issues.md` — a register with
severity (Critical/High/Medium/Low) and status (`open`, `routed`, `fixed`, `wontfix`). The
cross-cutting findings here are the ones that span modules; the registers are what you act on.

## Cross-cutting findings

### C1 — The build does not enforce the conventions it advertises

`06-conventions.md` requires `-Wall -Wextra` everywhere and zero warnings. Measured:

- `playos-platform-api` sets **no warning flags at all** (`CMakeLists.txt`), while
  `CONTRIBUTING.md:33` claims `-Werror` runs in CI. ✅ (re-checked 2026-12-24: still none)
- `playos-samples`: only `gl-wsi-demo` and `vulkan-wsi-demo` (2 of 19 `CMakeLists.txt`) set
  `-Wall -Wextra`. ✅ (re-checked 2026-12-24)
- `playos-refdistro/src/playos-net/CMakeLists.txt` sets none — the daemon that parses untrusted
  Wi-Fi input compiles silent. ✅ (re-checked 2026-12-24: only `test_profiles` has the flags)
- `playos-shell` and `playos-runtime` pass `-Wno-unused-parameter`, which hides the dead `fd`
  parameter in the trusted client.
- `playos-init` is the only repo that actually enables the full set.

Consequence: the "zero warnings" claim cannot be false, because warnings are never produced. This
is the highest leverage fix in the workspace: it is a two-line change per repo and it starts
reporting the class of defect that currently ships.

### C2 — Copy-paste that has already diverged

- **`playos-init`:** restart policy reimplemented 7× (`supervisor.c:644,674,868,970,1479,281` +
  net daemons); `monotonic_ms()` triplicated (`supervisor.c:41`, `main.c:68`, `thermal.c:41`);
  `json_string_field` exists twice with different bounds handling (`ipc_handler.c:120`,
  `supervisor.c:1559`). ✅ (three distinct helpers confirmed)
- **`playos-shell`:** the three divergent JSON parsers and duplicated Home/Users chrome were
  **resolved** by shared `json_util` and the `xmb_ui`/`xmb_layout` kit in S68–S70. ✅ (fixed)
- **`playos-refdistro`:** `is_gamepad_device`/`find_gamepad` duplicated between
  `installer/main.c:111-176` and `overlay/main.c:241-306`. ✅
- **`playos-samples`:** lifecycle boilerplate duplicated ~12×, which is precisely why the
  backgrounding contradiction (C3) spread.

### C3 — Untrusted strings reach filesystem paths and JSON

| Site | What reaches where | Status |
|---|---|---|
| `playos-init/src/supervisor.c:1666` | `game_id` validated only for empty; then `snprintf` into `/data/games/%s`, `/data/saves/%s`, `/data/cache/%s` (`:1714,1743,1816,1818`) and `/data/log/game-%s-stderr.log` | ✅ no `/` or `..` rejection anywhere |
| `playos-platform-api/src/playos_storage.c:91-100` | `PLAYOS_GAME_ID` → save/cache paths, no second layer | ⚠ |
| `playos-runtime/src/trusted_control.c` (6 sites) | `game_id`, `ssid`, `psk`, `path`, `target_disk` spliced into JSON with raw `%s` — a quote or backslash corrupts the frame | ⚠ |
| `playos-refdistro/src/playos-net` | SSID into JSON and into `SET_NETWORK "…"` unescaped; a rogue AP controls those bytes | ⚠ |

Mitigation today is the `0660 root:playos-trusted` socket for three of the four. `game_id` also
arrives via `playos.autostart` from the kernel cmdline, which is developer-controlled. So none is
a live exploit — all are one feature away from becoming one, and all violate an explicit rule.

### C4 — Error replies treated as success

`playos-runtime/src/trusted_control.c:76-92` rejects `Error`, `LaunchGameError`,
`ApplyUpdateError` centrally. `StartInstallerError` and `ConnectNetworkError` are **not** in that
set, so `start_installer_target()` and `connect_network()` return `0` on failure, contradicting the
header contract (`trusted_control.h:130-132`). ✅ (type list confirmed)

A failed install reported as accepted is the kind of bug that surfaces as "the bar sits at 0 %" —
which the map already records as a symptom.

### C5 — Leaks on live paths

- `playos-runtime/src/trusted_control.c:721-750` — `playos_trusted_shell_poll_json` returns 1
  without `playos_ipc_message_free(&msg)`, while `ipc_framing.c:320,347` heap-allocates on every
  parse. Every other operation in the file frees. ✅ This runs in the shell's loop during
  installs.
- `playos-shell/src/input.c:268-278` — the fallback gamepad fd is not closed when a named pad is
  found. ⚠ (once at startup)
- `playos-refdistro/src/playos-recovery/main.c:210` — `stbtt_GetCodepointBitmap` (malloc) per glyph
  per frame on the software-rendered recovery path. ⚠

### C6 — Contradictory examples in `playos-samples`

`sdk-reference` (the canonical sample) does `WaitTime(0.05); continue;` while backgrounded
(`src/main.c:183-189`), skipping `EndDrawing()`. `invaders` documents at `src/main.c:746-751` that
skipping `EndDrawing()` stops `PollInputEvents()` from pumping Wayland, so the compositor kills the
client in ~1.5 s. ✅ both exist, side by side, as the two samples a newcomer is told to copy.
Whether the kill actually happens is **unverified** — it needs one run on the Ally with the overlay
open. Until then, treat `invaders` as correct: it is the more specific claim and it names the log
line (`async: game crashed`).

### C7 — Safety-critical paths have no tests

| Path | Tests |
|---|---|
| A/B pivot + rollback | host test for `boot.json`; QEMU pivot script ✅ |
| Update verify/apply | `test_boot_slot` covers bundle parse/verify ✅ |
| Installer partitioning | none — needs root + a block device |
| Compositor state machine | none (`compositor-headless/nested` are built, **not** registered, and never run the event loop) ✅ |
| Trusted client | `profile-client` (S21) links the client but covers only the six profile wrappers; `trusted-control` covers the vendored server ✅ |
| Shell (~27k lines) | 21 pure-helper suites (`update_flow`, `hud_model`, `library_view`, `perf_stats`, `layout_math`, `gallery_scan`, `transition`, `downloads`, …); screens, input, loop untested |
| The two guard tools | never invoked by CI |

### C8 — Documentation that actively misleads

Already recorded per repo in [`MODULES/`](MODULES/README.md), but the pattern is worth naming: four
repos describe themselves as scaffolds that no longer exist, and three code comments describe
security properties that are not implemented (`trusted_client.c:5-12` env-var trust;
`compositor.c:487` peer credential check — see `G-036`; `playos_storage.h:71-72` "safe against
crashes" without `fsync`). A reader who trusts comments over code is misled in exactly the
security-sensitive places.

## Per-module summary

| Module | Best thing | Worst thing | Fix first |
|---|---|---|---|
| init | sandbox ordering documented and enforced; data-driven Landlock table; durable `boot.json` writes | `game_id` → path with no validation; `ApplyUpdate` runs synchronously inside PID 1's poll loop | `valid_game_id()` at the parse site |
| compositor | pure, tested GPU scoring; first-frame rule enforced; explicit DRM→software fallback | per-output `frame`/`present` listeners use a single `wl_listener` → list corruption on a second output | per-output listener structs |
| shell | pure models with 21 host suites; event-driven loop + vsync pacing verified; quirks documented | screens/input/loop still mostly device-verified; placeholder library data; blocking scans on enter | UI/loop test coverage (SHELL-01) + blocking-scans fix (SHELL-05) |
| platform-api | allocation-free; clean per-API files; cached evdev fds with the RCU reason written down | no warning flags; touch prototypes outside `extern "C"` → C++ link break | move 2 declarations inside `extern "C"`, add `-Wall -Wextra` |
| runtime | tight connect/send/recv/close; good XML docs | `_json` poll leaks 2 allocations per event; two `*Error` types return success | add the missing free; reject every `*Error` centrally |
| refdistro | install engine as one library driving three front-ends; command output captured for real diagnostics | parent-disk derived by stripping trailing digits in 3 places, while `format.c:126` does it correctly via sysfs | reuse `disk_name_of()`; escape SSIDs |
| samples | `invaders` is a genuinely shippable reference; shader-fallback detection | the canonical sample contradicts the correct lifecycle rule; no warning flags | make the suspended path draw-and-pump, like `invaders` |
| tools | scripts are readable, `set -eu`, `mktemp`/`trap`, real header comments | the musl ABI check reports instead of failing; guards never run in CI | make non-musl a hard error |

## Ranked fix list (whole workspace)

Ordered by risk removed per unit of effort. Each is independently shippable.

1. **`valid_game_id()`** in `playos-init` — reject empty, `/`, `..`, over-length at the one parse
   site. Closes the only real path-traversal hole. *(1 file, ~10 lines)*
2. **`playos_ipc_message_free` in `shell_poll_json`** — one line, stops a per-event leak in the
   shell's live loop. *(1 line)*
3. **Warning flags everywhere** — `-Wall -Wextra` on platform-api, samples, `playos-net`, and drop
   blanket `-Wno-unused-parameter`. Turns a written convention into a compiler-enforced one.
4. **Reject every `*Error` reply centrally** in `trusted_control.c` — fixes "failed install looks
   accepted" and deletes per-caller `strstr` checks.
5. **Move the two touch prototypes inside `extern "C"`** in `playos_input.h` — one-line ABI fix
   for every C++ consumer.
6. **`disk_name_of()` reuse in the installer** — removes three hand-rolled
   strip-trailing-digit sites that can select the wrong disk.
7. ~~**Per-output listener structs** in the compositor~~ — **fixed in S40** (`struct playos_output`).
8. **One JSON escape helper** used at all six interpolation sites (runtime, net, shell) — the
   runtime helper exists and covers only the profile wrappers.
9. ~~**Route shell screen transitions through one helper**~~ — **fixed in S70** (`shell_switch_screen`
   is the sole transition; S81/82 transition animations were reverted 2026-12-23).
10. **CI for the guards**: `sync-playos-protocol.sh --check` + `check-large-deletions.sh` in a
    workflow; add `add_test` for the compositor headless/nested targets (perf-stats was added in S62).

## What this review did not do

Read-only: nothing was built or run. "Tests pass" is unverified. Perf, memory profiles and
concurrency were not examined. Claims marked ⚠ need the same treatment as ✅: open the file
before acting on it — that is the whole point of the marks.
