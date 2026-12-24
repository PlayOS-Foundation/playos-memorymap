# playos-samples — quality assessment

> **scope** grades, strengths, weaknesses, patterns and the single most misleading claim for this
> module · **last-verified** 2026-12-24 · **source of truth**
> [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) + the per-module review · **cost** ~1.2k tokens

## Grades

| Dimension | Grade | Justification |
|---|---|---|
| Structure / layering | B | one `src/main.c` + one state struct per sample, cleanly separated from libplayos/raylib; all 19 now have a `CMakeLists.txt` (SAMP-03 fixed) |
| Readability | B+ | clean, consistently commented; deviations from upstream raylib examples documented with reasons |
| Error handling / robustness | C | unchecked `RL_CALLOC`/`RL_MALLOC`/`LoadTexture`; 10/19 samples take a backgrounding path the reference documents as fatal |
| Resource management | A− | no hot-path allocation; buffers allocated once and unloaded on exit; only OOM NULL-checks missing |
| Consistency (vs conventions) | C | `-Wall -Wextra` only in `gl-wsi-demo`/`vulkan-wsi-demo` (17 of 19 lack it); input and GLES claims split with no policy; `touch-demo` ignores logging/lifecycle rules |
| Testability / tests | D | zero tests anywhere; all logic in `main`, no seam |
| Documentation | B | per-file headers and most READMEs excellent; stale `AGENTS.md:3`, two samples without README |
| **Overall** | **B−** | readable, disciplined resource handling, undermined by unenforced conventions and copy-paste drift |

## Strengths

1. `invaders/src/main.c:698-796` — the one complete, shippable game: single state struct, no
   runtime allocation, dt-clamped simulation (`:741-742`), procedural SFX with careful
   `UnloadWave` (`:141-147`). ✅
2. `invaders/src/main.c:746-751` + `README.md:120-149` — documents the non-obvious rule that a
   backgrounded game must keep calling `EndDrawing()` because `PollInputEvents()` runs inside it.
   ✅
3. `spotlight/src/main.c:182-190`, `cel-shading/src/main.c:135-148`, `fog/src/main.c:128-138` —
   shader-fallback detection via `uniformLoc >= 0`, correctly noting `IsShaderValid` alone cannot
   catch a linker fallback.
4. `audio-sine/src/main.c:49-62` — phase carried across chunk boundaries so the tone joins
   seamlessly instead of clicking.
5. Consistent per-file headers documenting intentional deviations from upstream raylib examples.

## Weaknesses (ranked worst-first)

1. `sdk-reference/src/main.c:188-194` plus nine older raylib demos (`if (suspended) continue;`) —
   the backgrounded path skips `EndDrawing()` and contradicts the documented contract, silently
   killing the client. ✅ (C6) Cost: 10/19 samples reproduce the bug the most-thorough sample
   documents as fatal. `invaders` and the newer WSI/port samples get it right.
2. 17 of 19 `CMakeLists.txt` — no `-Wall -Wextra`, only C99 + `find_path`/`find_library`
   (`sdk-reference/CMakeLists.txt:33-39`); only `gl-wsi-demo` and `vulkan-wsi-demo` set the flags.
   ✅ (C1) Cost: silent warning drift.
3. `osk-demo/`, `touch-demo/` now have `CMakeLists.txt` (SAMP-03 fixed); `README.md` coverage
   still uneven.
4. `bullet-hell/src/main.c:90` (`RL_CALLOC` 500k), `bunnymark/src/main.c:92` (`RL_MALLOC` 80k),
   `spotlight/src/main.c:137` (`LoadTexture` logged but not gated). Cost: OOM / texture-load
   failure becomes a crash instead of a graceful message.
5. `touch-demo/src/main.c`, `osk-demo/src/main.c:30-96` — `printf` instead of `PLAYOS_LOG_*`;
   `touch-demo` omits `#include <playos/playos.h>` and exits via `WindowShouldClose`. Cost: breaks
   the logging/lifecycle contract; `touch-demo` is not really a PlayOS sample.
6. `invaders/src/main.c:111` — `s_rng` is a second global alongside `Game g` (`:100`). Cost: the
   reference sample breaks the one-global-struct convention at the exact place newcomers copy.

## Patterns

- **Single `main` + one state struct, zero hot-path alloc** — dominant; breaks in `invaders`
  (second global) and `touch-demo` (no PlayOS header).
- **Startup-allocate / exit-unload** — clean everywhere; breaks only on the missing NULL-checks.
- **Two input idioms** — `playos_input_*` (`invaders`, `sdk-reference`, `audio-sine`) vs raylib
  `IsGamepadAvailable`/`IsGamepadButtonDown` (most others); no policy names a canonical one.
- **Two GLES claims** — manifests say `gles3`; `audio-module:19`, `rotating-squares:5` say GLES2;
  `sdk-reference/README.md:57` records "EGL/GLES2".
- **Copy-pasted lifecycle boilerplate** (~12×) — the reason the backgrounding bug spread; the
  obvious seam for a shared helper.

## Honest note

The single most misleading thing is `AGENTS.md:3` — "Pre-implementation — repository scaffold
only. No sample projects" — while 19 complete samples ship, and the two reference samples
(`invaders`, `sdk-reference`) disagree on the backgrounding contract, so a newcomer has no
authoritative example to copy.
