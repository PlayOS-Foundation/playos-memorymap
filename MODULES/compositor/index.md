# playos-compositor — Wayland session, DRM/KMS, foreground state machine

> **module** `playos-compositor` · **install** `/usr/bin/playos-compositor` · **language** C99 +
> CMake, links wlroots 0.20 · **runs as** root, supervisor-managed, must not exit ·
> **last-verified** 2026-12-24 · **contract** ADR-0004, ADR-0008, ADR-0013,
> `playos-spec/src/wayland-protocol.md` · **cost** ~1.5k tokens

## What it is

The Wayland session and the only owner of DRM/KMS. It composites the shell, the game and the
overlay; it decides which of them is visible and which receives input; it strips reserved
buttons before any client sees them; and it brokers text entry for the on-screen keyboard.

40 tracked files, ~8.9k lines (the 2026-12-24 pass adds per-output display policy, boot-splash
first frame, PERF stats and download controls). wlroots 0.20 is not in Ubuntu 24.04 — see
[`../RECIPES/02`](../../RECIPES/02-build-compositor-host.md).

## Boundaries

- **Owns:** the display, the scene graph, xdg-toplevel tracking, seat input, reserved-button
  interception, the foreground state machine, GPU selection, the OSK broker, screencopy.
- **Must never:** exit (only `exit(1)` on unrecoverable DRM/KMS failure); create the backend or
  renderer twice; hardcode `/dev/dri/card0`; show a game before it commits a buffer.
- **Does not own:** process spawning (init), UI content (shell), game policy (init), game input
  API (`libplayos`).

## Where it sits

```mermaid
graph LR
  INIT[init] -->|spawns, supervises| COMP[compositor]
  COMP -->|WL socket playos-0, 0666| SHELL[shell]
  COMP -->|same socket| OVL[overlay]
  COMP -->|same socket| GAME[game]
  COMP <-->|compositor.sock| INIT
  RT[playos-runtime<br/>canonical XML] -.->|mirror| COMP
  COMP -.->|drmGetDevices2| DRM[(/dev/dri)]
```

## Entry points

- `src/main.c:8` — `main()`: reads `PLAYOS_BACKEND`, maps **only** `wayland` and `drm`
  (anything else, including `nested`, becomes headless), then init/start/run/destroy.
- `src/compositor.c:221` — `playos_compositor_start()`: display → backend → renderer/allocator →
  scene → seat → globals → socket (`playos-0`, `chmod 0666`) → backend start → readiness → IPC.
- `src/compositor.c:533` — `playos_compositor_run()` → `wl_display_run()`.
- `src/compositor_ipc.c:291` — connects to `/run/playos/compositor.sock` as the client side.
- `src/state_machine.c:41` — `playos_state_refresh()`: applies foreground state to the scene tree.

## Key files

| Path | Role |
|---|---|
| `src/compositor.c` | core: scene, toplevels, backend/renderer/seat/globals, socket, frame loop |
| `include/compositor.h` | `struct playos_compositor` + module API |
| `src/state_machine.c` | foreground machine, tree visibility, state events to init |
| `src/playos_manager.c` | `playos_manager_v1` + `playos_overlay_v1` globals |
| `src/trusted_client.c` | shell/overlay role claim; releases the role on disconnect |
| `src/text_input.c` | `playos_text_v1` OSK broker (accepts only the foreground client by pid) |
| `src/input.c` | pointer/touch forwarding via `wlr_cursor` + scene hit-test |
| `src/system_button.c` | reserved keycodes at the seat layer (SYSTEM, QUICK_MENU, F16/F17) |
| `src/gpu_discovery.c`, `src/gpu_score.c` | `drmGetDevices2()` + pure vendor/output scoring |
| `src/drm_backend.c`, `src/output_modes.c` | `WLR_BACKENDS=drm,libinput`, mode/scale selection |

## Interfaces

**Exposes**

- Wayland socket `/run/playos/playos-0` — `chmod 0666` on purpose: games are uid 1001 and must
  connect. Per-client trust is *supposed* to be enforced at protocol bind; see the gap below.
- Readiness file `/run/playos/compositor-ready` (`pid/socket/backend/ready=true`), written only
  after the backend starts. Init now connect-probes the socket instead of polling it.
- Globals: `wl_compositor`, `xdg_wm_base`, `zwlr_screencopy_manager_v1`, `playos_manager_v1`,
  `playos_overlay_v1` (v2), `playos_text_v1`.
- Logs: `/run/playos/log/compositor.log` + stderr; the `fps shell=N game=M present …` line is
  the fastest truth signal when debugging ([`../RECIPES/09`](../../RECIPES/09-debug-black-screen.md)).

**Consumes**

- `PLAYOS_BACKEND` = `wayland` | `drm` (default headless); `PLAYOS_RENDERER` forces
  `WLR_RENDERER` (init translates `playos.renderer=pixman` into it).
- `compositor.sock` messages: `SetExpectedGame`, `ClearExpectedGame`, `ForceTerminateGame`,
  `ShowOverlay`, `HideOverlay`.

## Build, test, run

```sh
source /opt/playos-deps/env.sh          # wlroots 0.20, wayland-protocols >= 1.47
cd playos-compositor
cmake -B build && cmake --build build -j"$(nproc)"
ctest --test-dir build --output-on-failure     # gpu-select, perf-stats

PLAYOS_BACKEND=headless ./build/playos-compositor
PLAYOS_BACKEND=wayland  ./build/playos-compositor     # inside an existing session
PLAYOS_BACKEND=drm      ./build/playos-compositor     # device only
```

`compositor-headless-test` and `compositor-nested-test` are built but **not** registered with
ctest.

## State and invariants

`struct playos_compositor` (`include/compositor.h:81`) is the single state, plus one deliberate
file-static `g_compositor` (`compositor.c:38`) for listener callbacks.

1. The compositor must not exit — a restart loses DRM master and the overlay never re-registers.
2. **First-frame rule:** `GAME_FOREGROUND` only after the game commits a `wl_buffer`
   (`compositor.c:780`, `state_machine.c:157`). A game that dies first hangs the session.
3. Reserved buttons are consumed before any client sees them (`system_button.c:64`).
4. GPU is discovered and scored, never hardcoded (`gpu_discovery.c:91`).
5. Backend/renderer created exactly once — re-running `wlr_renderer_init_wl_display` duplicates
   the `wl_shm`/`dmabuf` globals and the client aborts (`compositor.c:167`, `drm_backend.c:50`).

## Traps and known gaps

- **`playos_manager_v1` trust is not enforced.** `compositor.c:487` claims `SO_PEERCRED` at bind;
  `playos_manager_bind()` (`playos_manager.c:44`) does no credential check, and
  `trusted_client.c` only rejects a *second* claim and logs the holder's gid. With the socket at
  `0666`, any client that binds first wins the shell/overlay role. Window is narrow (the shell
  holds it; the overlay is usually disconnected) but it is a real gap against the spec's
  "trusted clients only". Tracked as `G-036`.
- `PLAYOS_BACKEND=nested` is documented in `AGENTS.md`/`README.md` and does nothing:
  `main.c:14-18` only maps `wayland`/`drm`, so `nested` silently becomes headless.
- Socket is `playos-0` (`compositor.c:122`); both local docs said `wayland-0` until 2026-11-12.
- The background scene rect must be lowered to the bottom, or it swallows every pointer/touch
  hit-test (`compositor.c:659`, `input.c:73`).
- Reserved-button aliases must stay in sync with
  `playos-platform-api/src/backends/backend_evdev.c` (`system_button.c:42`).
- Roles must be released on client disconnect, or a restarted shell is rejected with
  `role already taken` (`trusted_client.c:24`).

## Where to change what

| Want to change | File |
|---|---|
| foreground transitions / tree visibility | `src/state_machine.c` |
| protocol requests/events | `protocols/playos-v1.xml` (mirror!) + `src/playos_manager.c` |
| GPU selection / scoring | `src/gpu_discovery.c`, `src/gpu_score.c` |
| reserved-button intercept | `src/system_button.c` |
| pointer/touch routing | `src/input.c` |
| OSK broker | `src/text_input.c` |

## Read next

ADR-0004 (wlroots), ADR-0008 (GPU discovery), ADR-0013 (input delivery) in
[`../ADRS.md`](../../ADRS.md) · [`../08-gotchas.md`](../../08-gotchas.md) `G-024`, `G-025`, `G-028`,
`G-036` · [`../RECIPES/09`](../../RECIPES/09-debug-black-screen.md)
