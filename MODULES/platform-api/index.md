# playos-platform-api — `libplayos`, the only API games may use

> **module** `playos-platform-api` · **install** `libplayos.so.0` (SONAME `libplayos.so.0`,
> version 0.13.0) + `include/playos/*.h` · **language** C99 + CMake, shared library ·
> **last-verified** 2027-01-02 · **contract** `playos-spec/src/platform-api.md`, ADR-0009 ·
> **cost** ~1.6k tokens

## What it is

The public C ABI for games: system info, lifecycle, input, storage, audio, display, power,
logging, text entry. It is a **library, not a service**: it reads `/proc`, `/sys`, `/dev/input`
and the lifecycle pipe directly, and writes only to the one control socket for perf profiles.

13 public headers (12 module headers + `playos.h` master), 13 test files; current library is
`libplayos` 0.13.0 (minor 13): system, lifecycle, input (incl. touch), display, storage (incl.
removable), audio, power/quality, logging, account, device, cloud (incl. saves) and store. The ABI
is frozen at `PLAYOS_API_VERSION 1`.

## Boundaries

- **Owns:** the game-facing contract and its stability.
- **Must never:** change or remove a public symbol inside version 1 (deprecate with
  `PLAYOS_DEPRECATED`); change a signature without an ADR and a SONAME decision; link wlroots,
  libdrm or anything compositor-side; allocate in the input/audio hot path; expose one game's
  data to another.
- **Does not own:** the trusted control socket (`playos-runtime`), the lifecycle *pipe* (init
  creates it), the OSK rendering (overlay).

## Where it sits

```mermaid
graph LR
  GAME[game] -->|links| API[libplayos]
  SHELL[shell] -->|links| API
  OVL[overlay] -->|links| API
  API -->|reads| PROC[(/proc /sys /dev/input)]
  API -->|lifecycle fd| INIT[init]
  API -->|SetPerfProfile JSON| SOCK[[control.sock]]
  API -.->|not linked| COMP[compositor]
```

## Entry points

No `main()`. The public functions are the entry points:

- `include/playos/playos.h:16` — master include, `PLAYOS_API_VERSION 1`, version 0.13.0.
- `src/playos_lifecycle.c:58` — `playos_lifecycle_fd/poll/wait` over `PLAYOS_LIFECYCLE_FD`.
- `src/playos_input.c:27` — controller state dispatch + reserved-button stripping.
- `src/backends/backend_evdev.c:659` / `:744` — device discovery and state read.
- `src/playos_system.c:272` — `os_version()` reads `/EFI/playos/boot.json`.

## Key files

| Path | Role |
|---|---|
| `include/playos/playos.h` | master include, version macros, `PLAYOS_API` visibility |
| `include/playos/playos_input.h` | buttons, axes, touch, text entry, reserved-button enums |
| `include/playos/playos_lifecycle.h` | `PlayOSLifecycleEvent` (FOREGROUND…TERMINATE) |
| `src/backends/backend_evdev.c` | real backend: Ally 3-node discovery, face-swap, multitouch |
| `src/backends/gamepad_db.c` + `gamecontrollerdb.inc` | embedded SDL GameControllerDB remap |
| `src/playos_storage.c` | per-game paths derived only from `PLAYOS_GAME_ID` |
| `src/playos_audio.c` | ALSA master volume/mute, foreground-gated |
| `src/playos_power.c`, `src/playos_display.c` | battery/thermal/EPP; backlight via sysfs |
| `src/backends/backend_stub.c` | no-op backend for host dev and tests |

## Interfaces

**Exposes** — 9 public headers, `libplayos.so.0`, symbols `playos_*` (internal `playos__`),
weak hooks `playos__platform_text_*` for the OSK transport.

**Consumes**

- Env: `PLAYOS_LIFECYCLE_FD`, `PLAYOS_GAME_ID`, `PLAYOS_AUDIO_DEVICE`,
  `PLAYOS_ROG_ALLY_FACE_SWAP`, `XDG_DATA_HOME`, `HOME`, `LANG`.
- Files: `/EFI/playos/boot.json`, `/proc/*`, `/sys/class/{dmi,thermal,hwmon,power_supply,backlight,drm}`,
  `/dev/input/event*`.
- Socket: `/run/playos/control.sock` for `SetPerfProfile` only — the frame constants are
  **re-declared** here (`src/playos_power.c:33-36`), deliberately not vendoring `ipc.h`.

## Build, test, run

```sh
cd playos-platform-api
cmake -B build -DPLAYOS_BACKEND=stub && cmake --build build
ctest --test-dir build --output-on-failure     # 13: power gamepad_db desktop_shim storage storage_env storage_profile storage_removable account cloud cloud_saves device input store

cmake -B build -DPLAYOS_BACKEND=evdev && cmake --build build   # real input backend
```

ALSA development files are required **even for the stub build**. `test_desktop_shim` only
registers for the stub backend on non-Apple UNIX (`tests/CMakeLists.txt:21`).

## State and invariants

No single state struct — each translation unit owns file-static state
(`g_os_version`, `g_fd`/`g_last_event`, `g_install_path`, `g_mixer`, `evdev_fd`/`current_buttons`,
`g_cached`, `g_backlight_*`).

1. Reserved buttons (SYSTEM, QUICK_MENU, POWER) never reach a game snapshot
   (`src/playos_input.c:24,53`, `backend_evdev.c:179`).
2. ABI frozen: SONAME `libplayos.so.0`, `PLAYOS_API_VERSION` bumped on additive change.
3. Volume/mute setters apply only while foreground (`src/playos_audio.c:304,342`).
4. Storage paths derive only from `PLAYOS_GAME_ID` under one root (`src/playos_storage.c:39-106`).
5. No `exit()`/`abort()`; no allocation in the input/audio hot path; evdev drain capped at 64
   events per poll (`backend_evdev.c:240`).

## Traps and known gaps

- The repo's `AGENTS.md:3` still calls `playos_audio.c`, `playos_display.c` and `playos_power.c`
  "remaining stubs" — all three are implemented (ALSA mixer, backlight, battery/thermal/IPC).
  `README.md` also claims an `rcore_playos.c` and C++ wrappers that do not exist, and a
  `playos-runtime` dependency that is not in the code.
- Repeatedly opening/closing `/dev/input/eventN` costs tens of ms (RCU sync) and can stop the
  hid-asus node delivering buttons: handles are cached and discovery retried every 2 s
  (`backend_evdev.c:392-407`).
- ROG Ally face buttons are swapped by hardware (BTN_NORTH/BTN_WEST); auto-detected by
  name+phys, overridable with `PLAYOS_ROG_ALLY_FACE_SWAP` (`backend_evdev.c:93-103,589-601`).
- Adding a symbol: [`../RECIPES/08`](../../RECIPES/08-add-public-api-symbol.md).

## Where to change what

| Want to change | File |
|---|---|
| public API shape/version | `include/playos/playos_*.h`, `playos.h` |
| gamepad/input mapping | `src/backends/backend_evdev.c`, `gamepad_db.c`, `gamecontrollerdb.inc` |
| lifecycle semantics | `src/playos_lifecycle.c` |
| save/cache paths | `src/playos_storage.c` |
| power/battery/thermal/profile | `src/playos_power.c` |

## Read next

`playos-spec/src/platform-api.md` · ADR-0009 (gamepad DB) in [`../ADRS.md`](../../ADRS.md) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-009`, `G-033`
