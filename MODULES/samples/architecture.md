# playos-samples — internal architecture

> **scope** internal structure, control flow, the lifecycle state machine, concurrency and
> ownership inside one sample, and the seams the next feature will stress ·
> **last-verified** 2026-12-24 · **source of truth** `sdk-reference/src/main.c`,
> `invaders/src/main.c` (read directly) + [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) ·
> **cost** ~1.5k tokens

The overview ([`index.md`](index.md)) gives boundaries, entry points and interfaces. This page
goes one level down: the shared shape all 19 samples implement, and the two places that shape has
already diverged.

## Internal structure

Every sample is one `src/main.c` plus `manifest.json`, `CMakeLists.txt`, optional `assets/`.
There is deliberately no shared code between samples (`AGENTS.md:55` "self-contained"), so the
same ~100-line skeleton is copy-pasted ~19×. Each file decomposes into the same four subsystems:

- **Boot** — zero the state struct (`sdk-reference/src/main.c:151`), check the API version
  (`:160-163`), fetch the saves path (`:165-174`), then `InitWindow`/`SetTargetFPS` (`:177-178`).
- **Lifecycle** — `handle_lifecycle()` drains `playos_lifecycle_poll()` and flips two booleans
  (`:85-114`). This is the only path by which the game learns to pause, resume or exit.
- **Game loop + input** — one `while (g.running && !WindowShouldClose())` loop (`:180-229`)
  that reads the controller, advances the simulation, and draws.
- **Teardown** — save-and-exit (`:231-234`): persist state, `CloseWindow()`, log the frame count.

State is one global struct per sample: `ReferenceState g` (`sdk-reference/src/main.c:26-37`),
`Game g` (`invaders/src/main.c:100`). It holds the two flags that matter — `running` and
`backgrounded` — plus sample-specific fields.

## Control flow

```mermaid
sequenceDiagram
    participant INIT as playos-init
    participant SAMP as sample (main loop)
    participant COMP as compositor
    Note over INIT,SAMP: lifecycle events over PLAYOS_LIFECYCLE_FD
    INIT->>SAMP: FOREGROUND / BACKGROUND / SUSPEND / RESUME / TERMINATE
    SAMP->>SAMP: handle_lifecycle() flips running / backgrounded
    SAMP->>COMP: EndDrawing() pumps Wayland + commits a buffer
    Note over SAMP,COMP: skip EndDrawing() while backgrounded = client killed ~1.5 s
```

The load-bearing coupling is the last arrow: on the PlayOS raylib backend, `PollInputEvents()` —
the only thing that reads the Wayland socket — runs *inside* `EndDrawing()`
(`invaders/src/main.c:746-751`). A frame that skips `EndDrawing()` stops servicing the
compositor, which kills the client ~1.5 s later (`invaders/README.md:131-136`). 10 of 19 samples
still skip `EndDrawing()` while backgrounded (`sdk-reference` via `WaitTime(0.05); continue;`, nine
older raylib demos via `if (suspended) continue;`); `invaders` and the newer WSI/audio/port samples
pump the loop correctly.

## State machines / lifecycles

```mermaid
stateDiagram-v2
    [*] --> Running : boot
    Running --> Backgrounded : BACKGROUND / SUSPEND
    Backgrounded --> Running : FOREGROUND / RESUME
    Running --> Dead : TERMINATE
    Backgrounded --> Dead : TERMINATE
```

The sample-level machine is two booleans (`running`, `backgrounded`) driven by five events
(`sdk-reference/src/main.c:85-114`). `invaders` layers a second, game-level machine on top —
`ST_PLAY`/`ST_OVER`/`paused` (`invaders/src/main.c:752-759`) — gated on the same lifecycle flags.
The two are independent: pausing the *game* must never pause the *frame*.

## Concurrency and ownership

Single-threaded, single-process, no locks. The only "concurrency" is external: the lifecycle
pipe is a separate fd read by `playos_lifecycle_poll()`, and the Wayland socket is pumped by
`EndDrawing()`. Both are serviced from the same loop, so correctness depends on that loop always
reaching `EndDrawing()`.

Ownership: each sample owns its raylib window (`InitWindow`/`CloseWindow`), its audio device
(`InitAudioDevice`/`CloseAudioDevice`, `invaders/src/main.c:722,790`), and every bulk buffer.
The rule is startup-allocate / exit-unload — no allocation in the loop. The saves *directory* is
owned by libplayos; the sample only reads/writes files under `playos_storage_get_saves_path()`
(`sdk-reference/src/main.c:53-83`).

## Invariants that shape the design

1. `libplayos` only — never `/run/playos`, DRM or compositor internals (overview boundary).
2. `BACKGROUND`/`SUSPEND` must reach near-zero CPU, but must still `EndDrawing()` every frame.
3. `TERMINATE` is the only reliable exit; `WindowShouldClose()` is never fed by the PlayOS
   backend, so the loop's real exit condition is `g.running` (`sdk-reference/src/main.c:180`).
4. `manifest.json` keeps `executable: "bin/game"`, `api_version: 1`; `RUNTIME_OUTPUT_DIRECTORY`
   is `build/bin` (`sdk-reference/CMakeLists.txt:37-39`).
5. B (EAST) is free for games; SOUTH is the confirm. `sdk-reference` uses EAST to exit
   (`:197-199`).

## Where this design will bend

- **The copy-pasted lifecycle skeleton** (~12×, [`CODE-REVIEW.md`](../../CODE-REVIEW.md) C2) is
  the seam that spread the backgrounding bug. The next move is a shared frame helper — and it must
  encode invariant #2, not just the boilerplate.
- **Two competing input idioms** — `playos_input_*` (`invaders`, `sdk-reference`) vs raylib
  `IsGamepadButtonDown` (`spotlight`, `bullet-hell`, …) — with no policy naming a canonical one.
- **Two competing GLES claims** — manifests say `gles3`; `audio-module/src/main.c:19` and
  `rotating-squares/src/main.c:5` say GLES2; `sdk-reference/README.md:57` records "EGL/GLES2".
- **No build or test seam** — each `CMakeLists.txt` is self-contained and none sets `-Wall
  -Wextra`; nothing catches a new sample that repeats an old mistake.

## Read next

[`index.md`](index.md) · [`../platform-api/`](../platform-api/index.md) · [`../tools/`](../tools/index.md) ·
[`../../CODE-REVIEW.md`](../../CODE-REVIEW.md)
