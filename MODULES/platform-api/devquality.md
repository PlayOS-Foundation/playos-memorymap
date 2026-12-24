# playos-platform-api — development quality

> **scope** quality assessment of `playos-platform-api`: grades, strengths, weaknesses, patterns ·
> **last-verified** 2026-12-24 (host test count refreshed; grades from the 2026-11-12 review) · **source of truth** the review in
> [`CODE-REVIEW.md`](../../CODE-REVIEW.md), claims re-read in `playos-platform-api/` ·
> **cost** ~1.5k tokens

Assessment from the 2026-11-12 read-only review; grades are judgement, the evidence columns are
what matter. ✅ = re-read in source; ⚠ = reviewer judgement not independently confirmed.

## Grades

| Dimension | Grade | Why |
|---|---|---|
| Structure | C | clean per-API files, no central state struct — a dozen file-scope globals instead |
| Readability | B | discovery separated from decision; rationale comments land at the line they bite |
| Errors | C | substring IPC accept; no magic/length validation; no warning flags to catch the rest |
| Resources | B− | allocation-free, cached fds with RCU rationale — touch drain unbounded |
| Conventions | D | warning flags absent, IPC constants re-declared, bare `extern` for an internal fn |
| Tests | C | 6 host tests (adds `test_storage`, `test_storage_profile`, `test_storage_env`); the IPC reply parser and evdev backend remain untested |
| Docs | B | mostly current — `AGENTS.md` and two docblocks mislead |
| **Overall** | **C+** | allocation-free and readable, undermined by unenforced conventions and copy-paste |

## Strengths

- `src/backends/backend_stub.c:77-105` — `backend_stub_state_from_keys` is a pure
  key-bitmap → controller-state function; the one genuinely unit-testable seam.
- `src/backends/backend_evdev.c:392-453` — node-fd cache with the *reason* written down (close →
  `synchronize_rcu` ~0.4 s; reopen can stop hid-asus).
- `src/backends/gamepad_db.c` + `tests/test_gamepad_db.c:57-77` — 500+ GameControllerDB entries
  exercised by a host test.
- `src/playos_audio.c:104-124` — mixer-name priority arrays (`Headphone` vs `Speaker`) fix a real
  Ally routing bug; the rationale is a full comment, not a magic list.
- `src/playos_input.c:19-25,52-53` — reserved-button mask centralized in one place, stripped in
  one public-layer spot.

## Weaknesses (ranked worst-first)

1. **No warning flags.** `CMakeLists.txt` sets none, while `CONTRIBUTING.md:33` claims `-Werror`
   runs in CI. ✅ (CODE-REVIEW C1) → `issues.md` API-03.
2. **Touch prototypes outside `extern "C"`.** `include/playos/playos_input.h:35-45` — two public
   touch functions are declared before the `extern "C" {` at `:47`, breaking every C++ consumer.
   → API-01.
3. **Atomic write not crash-safe.** `src/playos_storage.c:147-171` writes temp + `rename` with no
   `fsync`, yet `include/playos/playos_storage.h:71-72` calls it "safe against crashes". → API-02.
4. **IPC reply accepted by substring.** `src/playos_power.c:275-336` scans for `"accepted":true`
   and never validates the frame magic/length — garbage reads as success. → API-04.
5. **Post-resume audio gate.** `playos_lifecycle_is_foreground()` is `g_last_event == FOREGROUND`
   (`src/playos_lifecycle.c:118-120`), but resume sends only `RESUME`
   (`playos-init/src/shutdown.c:139-167`); the setters at `src/playos_audio.c:304,344` stay gated.
   → API-05.
6. **`PLAYOS_GAME_ID` → paths with no `/`/`..` rejection.** `src/playos_storage.c:91-100` ⚠
   (CODE-REVIEW C3); defense-in-depth only, init validates first. → API-06.

## Patterns

- **Allocation-free file-static state** — held consistently across all eight `playos_*.c`; no
  heap, no leaks possible by construction.
- **Compile-time backend selection** — `backend_evdev.c` / `backend_stub.c`; note the stub build
  still compiles evdev + gamepad_db on non-Apple UNIX (`CMakeLists.txt:44-51`).
- **Poll, never push** — the game drives every call; the library has no event loop.
- **Weak-hook transport seam** — `playos__platform_text_*` breaks the "never link compositor
  side" rule without a hard dependency.
- **DRY breaks where it is easy to fix** — `monotonic_ms()` and `read_int_file()` are duplicated
  between `playos_power.c:40-45,51-62` and `playos_display.c:25-43`; the bare
  `extern int playos_lifecycle_is_foreground(void)` at `playos_audio.c:30` has no internal header.

## Honest note

The most misleading thing is the header comment at `src/backends/backend_evdev.c:36-41`, which
says reserved buttons are "stripped from game-facing snapshots" in the backend — they are not:
they are stored into `current_buttons` (`:300-308`) and stripped only later in the public layer
(`playos_input.c:52-53`). `backend_evdev.h:19` gets it right; the `.c` comment contradicts it. A
close second is `playos_storage.h:71-72` "safe against crashes" with no `fsync` — a reader who
trusts comments over code is misled in exactly the data-integrity place.
