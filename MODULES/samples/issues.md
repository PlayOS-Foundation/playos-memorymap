# playos-samples — issue register

> **scope** actionable issues for this module, each traced to the review or to code ·
> **last-verified** 2027-01-02 · **source of truth**
> [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) + the repo · **cost** ~0.9k tokens

## Severity rubric

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

## Issues

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| SAMP-01 | High | Backgrounded samples skip `EndDrawing()`, stopping `PollInputEvents()` | `sdk-reference/src/main.c:436-442` (`WaitTime(0.05); continue;`; draw at ~`:489`) + nine `if (suspended) continue;` demos; counter-doc `invaders/src/main.c` | compositor kills the client ~1.5 s later; overlay/exit never completes; hard reboot | open (10/21 samples) |
| SAMP-02 | Medium | `-Wall -Wextra` absent in 17 of 20 release samples (only `cpp-demo`/`gl-wsi-demo`/`vulkan-wsi-demo` set it) | `sdk-reference/CMakeLists.txt:33-39` | silent warning drift; the "zero warnings" convention is unfalsifiable | open |
| SAMP-03 | Medium | `osk-demo/` and `touch-demo/` shipped no `CMakeLists.txt` / `README.md` | `osk-demo/`, `touch-demo/` | two shipped samples unbuildable via the documented per-sample flow | fixed 2026-12-24 (`CMakeLists.txt` now present in all 21) |
| SAMP-04 | Medium | Bulk allocations un-NULL-checked; `LoadTexture` not gated | `bullet-hell/src/main.c:90`, `bunnymark/src/main.c:92`, `spotlight/src/main.c:137` | OOM / texture-load failure → crash instead of a graceful message | open |
| SAMP-05 | Low | `touch-demo` uses `printf`/`WindowShouldClose` exit and omits `playos.h` | `touch-demo/src/main.c`, `osk-demo/src/main.c:30-96` | breaks the logging/lifecycle contract; not really a PlayOS sample | open |
| SAMP-06 | Low | Second global mutable state in the reference game | `invaders/src/main.c:111` (`s_rng`), `:100` (`Game g`) | breaks the one-global-struct convention where newcomers copy from | open |
| SAMP-07 | Medium | GLES claim drift: manifests say `gles3`, code says GLES2 | `audio-module/src/main.c:19`, `rotating-squares/src/main.c:5` vs `manifest.json` | doc/code divergence; wrong shader-feature expectations | open |
| SAMP-08 | Low | Two input idioms with no canonical policy | `playos_input_*` (`invaders`, `sdk-reference`) vs raylib `IsGamepadButtonDown` (others) | new samples pick inconsistently; behavior/hold semantics drift | open |

## Dependency between issues

- Land **SAMP-02** first: `-Wall -Wextra` will surface warnings in the very files **SAMP-01**
  touches, and is the cheapest gate against regressions while that fix spans ~12 files.
- **SAMP-03** before **SAMP-05**: `touch-demo` cannot be built or verified until it has a
  `CMakeLists.txt`.
- **SAMP-01** is independent of the rest but is safest after **SAMP-02**.

## Closing an issue

1. Change the code (for SAMP-01: all ~12 copies, or extract one shared lifecycle helper).
2. Add or adjust the host test — here that is the sample's `cmake --build` plus a run check;
   there is no ctest harness in this repo yet.
3. Flip `Status` to `fixed` and bump `last-verified` in this file's header.
