# playos-shell — architecture

> **scope** internal structure, control flow, state machines, ownership and the seams of the shell
> process · **last-verified** 2026-11-12 · **source of truth** `playos-shell/src/` + `include/` (read) ·
> **cost** ~2k tokens

The shell is one process, one thread, one event loop. Below is how that loop is carved into screens
and who owns which state — where the design is cleanest, and where it is already drifting.

## Internal structure

Two parallel UI stacks in one process. The default is the raylib screens (`screen_*.c`); the optional
LVGL stack (`lv_screen_*.c` + `theme.c` + `shell_lvgl.c`) renders into a raylib texture, gated at
runtime by `/data/config/lvgl-shell` (`shell_lvgl.c:45`). Both are driven by the same loop in `main.c`
— LVGL replaces only screen update/draw, never the input or lifecycle plumbing.

Shared seams (not duplicated): `render_util.c` is the only file that calls raylib draw primitives;
`gamepad_db.c` maps pad name → icon and remap; `screencopy.c` owns the single
`zwlr_screencopy_manager_v1` path; `input.c` owns evdev. Screens otherwise call JSON, sysfs and
`mount()` directly rather than through a data layer — the abstraction stops at rendering.

State lives in one `struct playos_shell` (`include/shell.h:50`): the screen enum `:27-34`, **both**
`previous_screen` `:53` and `prev_screen` `:117` (see "Where this design will bend"), and the
reserved-fd table `:41-46` (`SHELL_MAX_RESERVED_FDS 8`). File-scope globals break the one-struct
rule: audio `main.c:77-92`, the network panel `screen_network.c:51-79`, input remap `input.c:120-121`.

## Control flow

One iteration of the loop, `main.c:847-1166`, in order:

```mermaid
graph TD
  POLL[shell_input_poll — evdev decode] --> GEST[reserved-button gestures: screenshot / overlay]
  GEST --> AUDIO[audio bootstrap + defaults + UI sounds]
  AUDIO --> LIFE[lifecycle poll — PLAYOS_LIFECYCLE_FD]
  LIFE --> TRUST[trusted event poll — shell_poll_json]
  TRUST --> UPD{suspended or LVGL?}
  UPD -->|no| SCREEN[screen_NAME_update]
  UPD -->|yes| SKIP[skip screen update]
  SCREEN --> DRAW[damage-driven draw]
  SKIP --> DRAW
  DRAW --> THROTTLE{idle?}
  THROTTLE -->|yes| SLEEP[usleep 4000]
  THROTTLE -->|no| POLL
  SLEEP --> POLL
```

Input is polled **every** iteration (`main.c:853`); only the draw is throttled — idle frames do
`usleep(4000)` after the damage check (`main.c:1104-1112`). Trusted events arrive as JSON and dispatch
in one long `if/else` chain (`main.c:935-1042`); reserved SYSTEM/QUICK_MENU taps are one-poll gestures (`main.c:869-890`), never hold detection.

## State machines / lifecycles

Screens form a shallow graph, not a stack. Navigation goes through `shell_switch_screen`
(`main.c:650-663`), which records `previous_screen`, sets `current_screen`, then calls the target's
`_enter` via a switch:

```mermaid
stateDiagram-v2
  [*] --> HOME
  HOME --> LIBRARY
  LIBRARY --> GAME_DETAIL
  HOME --> SETTINGS
  SETTINGS --> RECOVERY
  SETTINGS --> INSTALLER
  GAME_DETAIL --> HOME
  RECOVERY --> HOME
  INSTALLER --> HOME
```

The lifecycle state machine is external — init/compositor drive it and the shell only reacts.
Foreground changes flip audio ownership: release the PCM when a game starts, re-acquire on exit or
crash (`main.c:233-250`, ADR-0007). `SUSPEND`/`RESUME` toggle a flag that skips screen update
(`main.c:1055-1064`) while input and trusted polling keep running.

## Concurrency and ownership

Single-threaded: no threads, no locks, no atomics. Sequencing is explicit order in the loop.
Ownership:

- evdev fds → `input.c`, one per node, opened once and tracked in the reserved-fd table.
- audio PCM → the shell, but yielded to a foreground game (ADR-0007).
- the trusted control connection → one persistent connection; a second one before `QueryStatus`
  deadlocks the single-connection server (`main.c:795-799`).
- Wayland/EGL surfaces → the vendored `rcore_playos.c` backend, not the shell.

The cost of single-threaded design is that any blocking call in a `_enter` (mount, sysfs scan) stalls
input for its duration — see "Where this design will bend".

## Invariants that shape the design

1. The shell never exits except on unrecoverable init failure; init supervises it.
2. B is always back, A is always select; navigation is controller-only.
3. No direct control-socket use — go through `libplayos`; evdev is the documented exception.
4. One audio owner at a time (ADR-0007).
5. 60 fps target; idle redraw throttled while input stays at full rate.
6. Every screen implements the `screen_NAME_enter/update/draw` trio and is wired into the switch.

## Where this design will bend

- **Two "previous screen" fields** (`previous_screen` `shell.h:53` vs `prev_screen` `shell.h:117`)
  already drift — several transitions set `current_screen` directly instead of calling
  `shell_switch_screen` (`screen_settings.c:585-586,626-627`, `screen_home.c:43-47`).
- **File-scope mutable state** in `screen_network.c` and `input.c` fights the one-struct rule; a
  second gamepad or a re-entrant network scan will expose it.
- **Three JSON parsers** (`main.c:45-71`, `screen_network.c:91-121`, `screen_library.c:34-107`) with
  three tolerance levels; two reject valid JSON with a space before `:`.
- **Blocking `_enter`** (`screen_settings.c:351-399` mounts `/sys/class/block`) is tolerable at
  startup but a slow device becomes a dropped input frame.
