# playos-platform-api — internal architecture

> **scope** internal structure, control flow, state machines, concurrency and ownership of the
> game-facing library `libplayos` · **last-verified** 2026-11-12 · **source of truth**
> `playos-platform-api/src/` + `include/playos/` (read 2026-11-12) · **cost** ~2k tokens

The module boundary, entry points and interfaces live in [`index.md`](index.md); this page is the
internal view — how the translation units connect, how data flows, and where the design bends.

## Internal structure

There is no `main()` and no single state struct. Each public domain (`playos_*.c`) owns its own
file-static state; one of two input backends is selected at compile time; the library never
allocates.

```mermaid
graph TD
  GAME[game / shell / overlay] --> PUB[public layer: playos_*.c]
  PUB --> SYS[playos_system.c: /proc /sys /EFI/playos/boot.json]
  PUB --> LC[playos_lifecycle.c: PLAYOS_LIFECYCLE_FD]
  LC -->|g_last_event| AUD[playos_audio.c: foreground gate]
  PUB --> IN[playos_input.c: reserved-button strip]
  IN --> BEV[backend_evdev.c: evdev fds + RCU cache]
  IN --> BST[backend_stub.c: pure key bitmap]
  IN --> GDB[gamepad_db.c: SDL GameControllerDB]
  IN -.->|weak playos__platform_text_*| TEXT[(text / OSK transport)]
  PUB --> STO[playos_storage.c: PLAYOS_GAME_ID paths]
  PUB --> PWR[playos_power.c: SetPerfProfile frame]
  PWR -->|SOCK_SEQPACKET| SOCK[[/run/playos/control.sock]]
```

| Group | Files | Responsibility |
|---|---|---|
| public | `playos_system.c` … `playos_logging.c` | one translation unit per public header; file-static state |
| lifecycle | `playos_lifecycle.c` | reads the pipe, holds `g_last_event`, exposes `is_foreground()` |
| input | `playos_input.c` | controller snapshot + reserved-button strip; weak text hooks |
| input backends | `backend_evdev.c`, `backend_stub.c` | real evdev backend / no-op backend for host + tests |
| gamepad map | `gamepad_db.c` + `gamecontrollerdb.inc` | embedded SDL GameControllerDB remap |
| storage | `playos_storage.c` | per-game paths from `PLAYOS_GAME_ID`; atomic write |
| power/display | `playos_power.c`, `playos_display.c` | battery/thermal/EPP/IPC profile; backlight sysfs |
| audio | `playos_audio.c` | ALSA mixer, foreground-gated setters |

## Control flow

The library is **polled, never pushed** — a game calls `playos_*` functions from its own loop.

- **Input:** `playos_input_poll()` → backend snapshot (`backend_evdev.c:659`) → reserved-button
  strip in the public layer (`playos_input.c:52-53`) → copy to the caller.
- **Lifecycle:** `playos_lifecycle_poll()` reads the non-blocking fd (`playos_lifecycle.c:63-83`)
  and updates `g_last_event`; audio setters gate on `playos_lifecycle_is_foreground()`
  (`playos_audio.c:304,344`).
- **Power profile:** builds a PLOS frame with re-declared constants (`playos_power.c:33-36`), sends
  over `SOCK_SEQPACKET`, treats a reply with `"accepted":true` as success (`playos_power.c:275-336`).
- **Storage:** `PLAYOS_GAME_ID` → `snprintf` games/saves/cache (`playos_storage.c:91-100`), then temp+`rename` (`:147-171`).

## State machines / lifecycles

Lifecycle is a 5-state enum `FOREGROUND … TERMINATE` (`include/playos/playos_lifecycle.h:17-23`);
`g_last_event` defaults to `FOREGROUND` (`playos_lifecycle.c:28`) so a game that never polls is
assumed foreground.

The audio mixer is the one *positive* retry loop in the library:

```mermaid
stateDiagram-v2
  [*] --> UNINIT
  UNINIT --> OPEN : audio_mixer_get()
  OPEN --> UNAVAILABLE : open/attach/load fails
  UNAVAILABLE --> OPEN : 2 s retry
  OPEN --> OPEN : set volume/mute (foreground only)
```

`audio_mixer_get()` retries open every 2 s (`AUDIO_MIXER_RETRY_INTERVAL_SECONDS`,
`playos_audio.c:220-239`). The *negative* caches never retry: backlight (`playos_display.c:80-83`)
and touch (`backend_evdev.c:851-855`) cache failure forever — the mixer recovers, the sensors do not.

## Concurrency and ownership

Strictly single-threaded: no threads, no locks, no allocation. Each translation unit owns its
file-static state (`g_last_event`, `g_mixer`, `evdev_fd`/`current_buttons`, `g_backlight_*`); the
only shared state is the immutable public ABI.

The evdev fd cache is the one subtle ownership point: handles are released through `node_fd_release()`,
which closes then `synchronize_rcu` (~0.4 s), because reopen costs tens of ms and can stop hid-asus
buttons (`backend_evdev.c:392-453`). Weak hooks `playos__platform_text_*` own the OSK seam, not transport.

## Invariants that shape the design

1. ABI frozen: SONAME `libplayos.so.0`, `PLAYOS_API_VERSION 1` (`include/playos/playos.h:15-16`).
2. No allocation in the input/audio hot path; no `exit()`/`abort()`.
3. Reserved buttons never reach a game snapshot (`playos_input.c:19-25,52-53`).
4. Storage paths derive only from `PLAYOS_GAME_ID` under one root (`playos_storage.c:39-106`).
5. Volume/mute setters apply only while foreground (`playos_audio.c:304,344`).

## Where this design will bend

- **Warning flags** — none are set; when `-Wall -Wextra` lands (API-03) a latent defect class
  surfaces in one compile.
- **Reserved-button strip lives in the *public* layer, not the backend** — the backend header
  comment claims otherwise (`backend_evdev.c:36-41` vs `backend_evdev.h:19`); only the comment is wrong.
- **C++ consumers** — the two touch prototypes sit outside `extern "C"`
  (`include/playos/playos_input.h:35-45`); the first C++ game link breaks until API-01.
- **IPC frame constants re-declared by hand** (`playos_power.c:33-36`, not vendoring `ipc.h`) —
  a divergence seam if `ipc.h` framing changes.

## Read next

[`devquality.md`](devquality.md) (grades + patterns) · [`issues.md`](issues.md) (defect ledger) ·
[`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) · [`../../08-gotchas.md`](../../08-gotchas.md) `G-009`, `G-035` ·
[`../RECIPES/08-add-public-api-symbol.md`](../../RECIPES/08-add-public-api-symbol.md) (additive ABI)
