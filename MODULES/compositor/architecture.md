# playos-compositor — internal architecture

> **scope** internal structure, startup order, foreground state machine, concurrency and
> ownership of `playos-compositor` · **last-verified** 2026-11-12 · **source of truth**
> `playos-compositor/src/` (read 2026-11-12) · **cost** ~1.7k tokens

Boundary, entry points and interfaces live in [`index.md`](index.md); this page is the internal view — subsystems, startup order, seams.

## Subsystems

`main.c` is a thin shell (map `PLAYOS_BACKEND`, init diagnostics, start/run/destroy); all real work sits behind `playos_compositor_start()` (`compositor.c:221`).

```mermaid
graph TD
  MAIN[main.c: backend env, diag init] --> COMP[compositor.c: display, scene, listeners, frame loop]
  COMP --> SM[state_machine.c: foreground + tree visibility]
  COMP --> INPUT[input.c + system_button.c: pointer/touch, reserved keys]
  COMP --> GPU[gpu_discovery.c + gpu_score.c: drmGetDevices2 + scoring]
  COMP --> BACK[drm_backend.c + output_modes.c: backend, mode/scale]
  COMP --> PM[playos_manager.c + overlay_manager.c: protocol globals]
  PM --> TC[trusted_client.c: role claim/release]
  COMP --> TEXT[text_input.c: OSK broker]
  COMP --> IPC[compositor_ipc.c: client on compositor.sock]
  IPC --> INIT[(playos-init)]
```

| Group | Files | Responsibility |
|---|---|---|
| entry | `main.c` | backend env mapping, diag init, start/run/destroy |
| core | `compositor.c` | display, backend/renderer/allocator, scene, toplevel tracking, listeners, frame loop |
| state | `state_machine.c` | foreground machine, tree visibility, `CompositorStateChanged` events |
| control | `compositor_ipc.c` | self-contained PLOS framing client on `/run/playos/compositor.sock` |
| protocol/trust | `playos_manager.c`, `overlay_manager.c`, `trusted_client.c` | bind + vtables; shell/overlay role claim and release |
| text | `text_input.c` | `playos_text_v1` OSK broker, pid/uid match |
| input | `input.c`, `system_button.c` | `wlr_cursor` + scene hit-test; seat-layer reserved keys |
| gpu | `gpu_discovery.c`, `gpu_score.c` | `drmGetDevices2()`; pure vendor/output scoring |
| backend | `drm_backend.c`, `output_modes.c` | `WLR_BACKENDS=drm,libinput`; mode/scale |
| ops | `diagnostics.c`, `readiness.c`, `renderer_gbm_egl.c` | log framing, ready file; the last is diagnostics-only now |

## Startup order

`playos_compositor_start()` (`compositor.c:221-530`) builds the session in one shot:

1. `g_compositor = c` (the one file-static back-pointer for listeners, `compositor.c:38`), then
   `wl_display_create()`, then `compositor_apply_renderer_preference`.
2. Backend selection. DRM: GPU-discovery retry loop 10 × 500 ms → probe → simpledrm → headless
   fallback (`compositor.c:250-257`). Non-DRM: headless/wayland autocreate.
3. Renderer + allocator — created exactly once (see the invariant below).
4. Scene graph + output layout, then `wlr_compositor_create`, xdg-shell, screencopy, seat, then
   the `playos_manager` / `playos_overlay` / `playos_text` globals.
5. `new_output` / `new_xdg_surface` listeners.
6. `system_button_init` + `input_init` **before** backend start.
7. `wl_display_add_socket("playos-0")` + `chmod 0666`.
8. `wlr_backend_start`, then `playos_readiness_signal` → `playos_compositor_ipc_start` → SIGTERM/SIGINT handlers.

## Foreground state machine

Five states in `state_machine.c`; `playos_state_refresh()` computes shell/game/overlay tree
visibility from `fg_state` + `overlay_visible`, and emits `CompositorStateChanged` over
`compositor.sock`.

```mermaid
stateDiagram-v2
  [*] --> SHELL_FOREGROUND
  SHELL_FOREGROUND --> GAME_STARTING : SetExpectedGame
  GAME_STARTING --> GAME_FOREGROUND : first buffer committed
  GAME_STARTING --> SHELL_FOREGROUND : game died pre-buffer
  GAME_FOREGROUND --> PLAYOS_UI_WITH_GAME_BG : ShowOverlay
  PLAYOS_UI_WITH_GAME_BG --> GAME_FOREGROUND : HideOverlay
  GAME_FOREGROUND --> TERMINATING_GAME : ForceTerminateGame
  PLAYOS_UI_WITH_GAME_BG --> TERMINATING_GAME : ForceTerminateGame
  TERMINATING_GAME --> SHELL_FOREGROUND : GameExited
```

Transitions: `SetExpectedGame` → `GAME_STARTING`; the first committed `wl_buffer`
(`compositor.c:780`, `state_machine.c:157`) → `GAME_FOREGROUND` + `GameSurfaceReady` with
`launch_token`; `ForceTerminateGame` → `TERMINATING_GAME`; `GameExited` → `SHELL_FOREGROUND`
(cancels text, clears `game_pid`, resets overlay on leaving game). `compositor_restack()`
(`compositor.c:54`) keeps shell-bottom / game-middle / overlay-top.

## Concurrency model

Strictly single-threaded: `wl_display_run()` (`compositor.c:533-538`) is the only loop; all work
happens in wlroots signals and timers. IPC reconnect is an `wl_event_loop_add_timer` with
exponential backoff 100 ms → 5 s (`compositor_ipc.c:209-249`). `g_compositor` exists because the
listener callbacks cannot `wl_container_of` and `handle_signal` needs it.

## Ownership & lifetimes

- The compositor owns the display, scene, output layout and seat; the DRM fd is owned by wlroots (discovery fd closed at `compositor.c:321`).
- `game_pid`, `shell_pid`, `expected_launch_token` live in `struct playos_compositor`.
- Per-toplevel `playos_toplevel_track` and per-keyboard `playos_keyboard` are heap-allocated, freed in their destroy listeners; links pre-inited for safe `wl_list_remove`.

## Structural seams

- **Single-listener-per-output** (`compositor.c:671-676`): `frame`/`present` are one
  `wl_listener` re-added per output — a second connector aliases the same link into two lists.
  Latent on handhelds, real on multi-monitor. → `issues.md` COMP-01.
- **`renderer_gbm_egl.c` is retired-but-named** — diagnostics-only now; the name overpromises.
- **`0666` socket trust** ([`G-036`](../../08-gotchas.md)) will bend when the security model is
  enforced at bind; today `playos_manager_v1` does no credential check.
- **Hand-rolled IPC framing** in `compositor_ipc.c` is self-contained by design (avoids linking
  init's lib) — a copy-paste seam by trade-off, not accident.
- **vtable pattern loosened** at `text_input.c:143`, which passes `c` as user-data rather than
  carrying its own context.

## Read next

[`devquality.md`](devquality.md) (grades + patterns) · [`issues.md`](issues.md) (defect ledger) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-024`, `G-025`, `G-028`, `G-036` · [`../ADRS.md`](../../ADRS.md) ADR-0004/0008/0013
