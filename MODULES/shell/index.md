# playos-shell — controller-first UI

> **module** `playos-shell` · **install** `/usr/bin/playos-shell` + `/usr/share/playos-shell/assets` ·
> **language** C99 + CMake, links vendored Raylib 6.0 + `libplayos` · **runs as** root (trusted
> Wayland client) · **last-verified** 2026-11-12 · **contract** ADR-0006, ADR-0007, ADR-0013,
> `playos-spec/src/playos-shell-spec.md` · **cost** ~1.5k tokens

## What it is

The console UI: home, library, game detail, settings (with Appearance tabs), network, recovery
and installer screens. It never dies on a game transition — init starts it once and restarts it
only if it crashes. Rendering is raylib through a custom Wayland/EGL backend; an optional LVGL
widget layer renders into a raylib texture (Sprint 18).

24 shell-owned source files, ~14k lines; the tree is large only because `external/raylib` and
`external/lvgl` are vendored (2803 tracked files total).

## Boundaries

- **Owns:** every screen, controller navigation, the in-process audio handoff, screenshots, the
  install front-end, the recovery screen as a shell mode.
- **Must never:** talk to the control socket directly (use `libplayos`), read `/dev/input` for
  anything except the reserved buttons, exit on its own, or block while a game runs.
- **Does not own:** compositing (compositor), process spawning (init), the game-facing API
  (`libplayos`), the installer engine (`libplayos-install` + worker).

## Where it sits

```mermaid
graph LR
  INIT[init] -->|spawns| SHELL[shell]
  COMP[compositor] -->|Wayland client| SHELL
  SHELL -->|libplayos| API[platform-api]
  SHELL -->|libplayos-trusted| RUNTIME[runtime]
  SHELL -->|control.sock via runtime| INIT
  SHELL -->|direct evdev| INPUT[(/dev/input)]
  SHELL -.->|optional| LVGL[playos-lvgl]
```

## Entry points

- `src/main.c:715` — `main()`: zero `struct playos_shell`, pick `SCREEN_HOME` (or recovery),
  load prefs, init evdev, `InitWindow()` through the PlayOS backend, register as trusted shell,
  then the loop (input → gestures → audio → lifecycle → trusted events → screen update/draw).
- `src/input.c:340` — `shell_input_init()`: gamepad node, reserved-button nodes, inotify hotplug.
- `external/raylib/src/platforms/rcore_playos.c` — the raylib backend: Wayland, `xdg_toplevel`,
  EGL/GLES2, swap. `:819` exposes the `playos_manager_v1` singleton for the shell handshake.
- `src/shell_lvgl.c` — LVGL layer; inert unless compiled in **and** `/data/config/lvgl-shell`
  exists at runtime.

## Key files

| Path | Role |
|---|---|
| `src/main.c` | entry, main loop, audio handoff, screenshots, boot-slot read, status bar |
| `include/shell.h` | `struct playos_shell`, `enum playos_screen`, all shared declarations |
| `src/input.c` | evdev decode: buttons, sticks, triggers, reserved keys, calibration, hotplug |
| `src/screen_*.c` | settings (largest, ~1.4k), network (~900), installer (~600), home, library, detail, recovery |
| `src/screencopy.c` | full-output PNG via `zwlr_screencopy_manager_v1` |
| `src/shell_lvgl.c`, `src/lv_screen_*.c`, `src/theme.c` | LVGL widget layer and converted screens |
| `src/gamepad_db.c`, `src/gamecontrollerdb.inc` | pad name/icon mapping |
| `protocols/playos-v1.xml` | **mirror** of the canonical XML in `playos-runtime` |

## Interfaces

**Exposes** — the binary and assets only. It is a Wayland client: binds `playos_manager_v1` and
calls `register_shell`.

**Consumes**

- Wayland (`WAYLAND_DISPLAY`, `XDG_RUNTIME_DIR`), set by init.
- `libplayos`: system, storage, lifecycle (`PLAYOS_LIFECYCLE_FD`), power, audio, logging.
- `libplayos-trusted`: `playos_trusted_launch_game`, `register_shell`, `show_overlay`,
  `query_status`, plus the persistent shell event stream. Enabled by `PLAYOS_TRUSTED_IPC`.
- Direct evdev `/dev/input/event*` — the one sanctioned exception, so SYSTEM/QUICK_MENU survive.
- Files: `/EFI/playos/boot.json` (read), `/data/config/{screenshot,lvgl-shell}`, `/data/updates/`,
  writes `/data/screenshots/`.

## Build, test, run

```sh
# libplayos must be discoverable first
cmake -B build && cmake --build build
cmake -B build -DPLAYOS_SHELL_EXPERIMENTAL_LVGL=ON    # optional widget layer
```

No ctest tests. Verification is a booted image plus on-device screenshots —
[`../RECIPES/05`](../../RECIPES/05-verify-on-ally.md).

## State and invariants

One `struct playos_shell` (`include/shell.h:50`); a few `static` globals for audio/foreground in
`src/main.c:77-92`.

1. Never `exit()` except on unrecoverable init failure — init supervises it.
2. **B is always back, A is always select**; controller-only navigation.
3. No direct control-socket use: go through `libplayos` (evdev is the documented exception).
4. One audio owner (ADR-0007): release the PCM when a game starts, re-acquire on exit or crash.
5. 60 fps target; idle redraw throttled to ~8 fps **while still polling input every iteration**.
6. Every screen implements `screen_NAME_enter/update/draw` and is wired into the switch in
   `src/main.c`.

## Traps and known gaps

- `rcore_playos.c` deliberately has **no `wl_surface_frame` pacing** — the compositor presents at
  its own cadence.
- Do not open a second trusted connection before `QueryStatus`: the single-connection server blocks
  on the unused fd and deadlocks the shell (`src/main.c:796-799`).
- Ally reserved buttons are momentary taps (press+release inside one poll) — tap semantics, not
  hold detection (`src/main.c:860-868`).
- Screenshots of a running game must use `zwlr_screencopy_manager_v1`; `LoadImageFromScreen()`
  only sees the shell's own surface (`src/screencopy.c:1-14`).
- The ALC294/CS35L41 card appears seconds after boot, so audio init is retried per frame with a
  1 s cooldown (`src/main.c:136-210`).
- `UPDATE_PROGRESS` events arrive as a bare type string, so the progress gauge reads 0 %
  (`src/main.c:1006-1016`).
- LVGL is **BGR in memory** while raylib RGB888 is RGB — see `G-032`.
- The repo's `AGENTS.md` still calls the screens stubs and references a `launcher.c` that does
  not exist; launch is `playos_trusted_launch_game(-1, game_id)` in
  `src/screen_game_detail.c:53`.

## Where to change what

| Want to change | File |
|---|---|
| add/change a screen | `src/screen_<name>.c` + decl in `include/shell.h` + switch in `src/main.c` |
| button/axis mapping | `src/input.c` |
| global state or screen enum | `include/shell.h` |
| install flow | `src/screen_installer.c` (+ `src/lv_screen_installer.c`) |
| Wayland/EGL/presentation | `external/raylib/src/platforms/rcore_playos.c` |
| theme | `src/theme.c` (+ LVGL style sets) |

## Read next

ADR-0006 (raylib), ADR-0007 (audio), ADR-0013 (input delivery) in [`../ADRS.md`](../../ADRS.md) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-032`, `G-033` · [`../09-next-steps.md`](../../09-next-steps.md)
for the on-device validation loop
