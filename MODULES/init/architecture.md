# playos-init — internal architecture

> **scope** how PID 1 is structured inside: subsystems, control/data flow, state machines, concurrency, ownership ·
> **last-verified** 2026-12-24 ·
> **source of truth** `playos-init/src/*.c`, `ipc/*.c`, `include/playos-init/init.h` ·
> **cost** ~2k tokens

Goes inside [`index.md`](index.md); read that for boundaries, entry points, interfaces and
invariants. This page covers the *shape* of the ~21k lines: how they split, how one event flows, which states exist, which seams the next feature will stress. (Line/count figures refreshed 2026-12-24; the structural analysis is from the 2026-11-12 read and predates Sprint 21 profiles, S46 boot-chain manager and S47/48 time/Wi-Fi additions.)

## Internal structure

One translation unit per concern; the three god-files (`mount.c`, `supervisor.c`, `ipc_handler.c`) hold ~5.4k of the ~14k lines — the dominant structural fact (see "Where this design will bend").

| Unit | Lines | Role |
|---|---|---|
| `src/main.c` | ~600 | boot sequence + the `for(;;)` supervision loop |
| `src/mount.c` | 1903 | virtual FS, GPT lookup, cmdline, squashfs pivot |
| `src/supervisor.c` | 2174 | fork/exec, restart policy, game launch + lifecycle |
| `src/ipc_handler.c` | 1381 | control-socket dispatch, events back to the shell |
| `src/boot_slot.c` | ~360 | `boot.json` read/write/increment/rollback |
| `src/update.c` | ~470 | `.playosb` verify + apply |
| `src/security/` | — | `sandbox.c`, `landlock.c`, `seccomp_filter.c`, `manifest_verify.c` |
| `ipc/` | — | framing (`ipc_framing.c`), server (`ipc_server.c`), `ipc.h` wire contract |

```mermaid
graph TD
  MAIN["main.c — boot + supervision loop"] --> MOUNT["mount.c — mounts, GPT, pivot"]
  MAIN --> SUPE["supervisor.c — fork/exec, restart, lifecycle"] --> SEC["security/ — sandbox, Landlock, seccomp"]
  MAIN --> IPC["ipc_handler.c — control-socket dispatch"] --> FRAME["ipc/ — framing + server"]
  MAIN --> BOOT["boot_slot.c — boot.json"]
  IPC --> UPD["update.c — .playosb apply"] --> BOOT
```

## Control flow

**Boot** (`src/main.c:149` → loop at `:468`): state init → virtual mounts → cmdline decisions
(`playos.mode=`, `playos.live=`, `playos.autostart=`) → udev → find ESP + boot counting (`:295-305`)
→ pivot into the active squashfs slot (`:347`, only returns on failure) → mount `/data` → IPC
servers (`control.sock`, `compositor.sock`) → spawn compositor, then shell → loop.

**The loop** (`src/main.c:468-604`) is the entire runtime: each pass runs `playos_ipc_server_poll`
and `playos_compositor_server_poll` (`:535-536`), a non-blocking recovery watch, zombie reap
(`:558`), then 1 Hz housekeeping (`:564-573`): `lifecycle_tick` + `thermal_tick` + `start_network`, with late-audio (~5 s) and boot-good (~60 s) one-shots. No thread; every event is a `poll()` wakeup.

**Data flow** is request → dispatch → side-effect → reply. A shell request hits `ipc_framing.c`
(magic + length + JSON body), `ipc_server.c` checks `SO_PEERCRED` (gid 1000 or uid 0), then
`ipc_handler.c:309` routes it: launch → `supervisor.c`, apply update → `update.c`, rollback → `boot_slot.c`; events back are pushed on the same socket.

## State machines / lifecycles

Four explicit machines; the first three are enums in `include/playos-init/init.h`.

- **Boot stage** `init.h:43-52`: START → MOUNTS → DATA_DISCOVERY → DATA_MOUNTED → IPC_READY → COMPOSITOR → READY (RECOVERY = 99). Logged, not re-entered. **Compositor** `init.h:56-61`: NOT_STARTED / STARTING / RUNNING / EXITED, feeds restart policy.
- **Game** `init.h:65-70`: the interesting one (below).
- **A/B slot** `boot_slot.c:258-304`: increment → mark-good → (strike 3) rollback + `sync()` + `reboot(RB_AUTOBOOT)` (`main.c:305-315`); rollback flips the slot, old health `bad`, new `pending`.

```mermaid
stateDiagram-v2
  [*] --> GAME_NONE
  GAME_NONE --> GAME_STARTING : launch request
  GAME_STARTING --> GAME_RUNNING : spawn ok
  GAME_STARTING --> GAME_NONE : spawn/exec fails
  GAME_RUNNING --> GAME_STOPPING : terminate request
  GAME_RUNNING --> GAME_NONE : self-exit
  GAME_STOPPING --> GAME_NONE : SIGCHLD reaped
```

Transitions: spawn → `GAME_RUNNING` (`supervisor.c:1901`); terminate → `GAME_STOPPING` (`:1929`);
reaped → `GAME_NONE` (`:1996`). Backgrounding is a flag, not a state: `game_background` records
`bg_since_ms` and sends the BACKGROUND lifecycle byte (`:2008-2029`); `lifecycle_tick` SIGSTOPs a non-cooperative game after `PLAYOS_GAME_PAUSE_TIMEOUT_MS` (500 ms) (`:2069-2088`).

**Update apply** (`update.c:406-467`) is its own mini-machine: verify → find the inactive
`playos-%c` partition → stream payload → `write_efi` (stub, `:445-447`) → advance slot
(`boot_count=0`, health `pending`) → write `boot.json` → `sync()`.

## Concurrency and ownership

Single-threaded throughout: one `struct playos_init_state g_state` (`main.c:39`) owns all runtime
state and the loop is the only place anything runs. No locks, no threads, no async I/O — so
blocking a loop iteration blocks the whole system, which is why synchronous `ApplyUpdate` (`ipc_handler.c:1031`) is a real hazard (see the issue register).

- **SIGCHLD** is the one concurrency signal: `g_got_sigchld` (`supervisor.c:82`) is set in the handler and drained in the loop (`supervisor.c:395-397`).
- **Ownership**: `main.c` owns the loop and `g_state`; `supervisor.c` owns per-child state inside that struct; `ipc_handler.c` owns request parsing; `boot_slot.c`/`update.c` own their on-disk artifacts; `ipc/` owns sockets and framing.
- **Globals outside `g_state`** are the exception: `g_net` (`supervisor.c:131`), `s_update_in_progress` (`update.c:318`), `dbg_fd`/`dbg_total` (`audio_debug.c:28-29`), thermal thresholds (`thermal.c:320-322`). All static and file-scoped, but they break the rule.

## Invariants that shape the design

The six runtime invariants live in [`index.md`](index.md). These four shape the *structure*:

1. **Static musl, no NSS, no shared libs** — forces the hardcoded gid-1000 peer check (`ipc/ipc_server.c:81`) instead of `getgrnam()`, and no stdio in PID 1.
2. **PID 1 must never exit** — the loop is `for(;;)` with an unreachable tail (`main.c:606`); every failure path degrades, none `exit()`.
3. **Drop credentials before `exec`, never after** — the sandbox order is fixed and documented (`sandbox.c:66-74`) and the drop hard-fails (`security.h:44-46`).
4. **Persistent state only on `/data` and `boot.json`** — writes go through tmp + fsync + rename (`boot_slot.c:222-250`); the squashfs root is read-only.

## Where this design will bend

The seams the next feature will stress, in likely order:

- **`game_id` interpolation** — one unchecked string is spliced into four paths (`supervisor.c:1714,1743,1816-1818`, `landlock.c:107`). Any feature that takes a game id from a less-trusted source (store, cloud saves, downloads) turns today's "one feature away" into a path escape.
- **Restart-policy duplication** — 7 near-identical `*_should_restart` functions (`supervisor.c:644,674,868,970,1479,281` + net daemons). Adding a supervised process means copy #8, and any behavior change must be made 8 times or diverge.
- **Synchronous `ApplyUpdate`** — `ipc_handler.c:1031` applies a `.playosb` inside the poll loop. A larger payload or slower flash stalls reaping, thermal, and lifecycle for seconds; the fix is a worker or a state machine.
- **God-file growth** — `supervisor.c` (2174) and `mount.c` (1903) are past the point where a new feature fits a named function; the natural move is one more appended helper, which is exactly how the restart-policy and JSON duplicates happened.

Related: [`CODE-REVIEW.md`](../../CODE-REVIEW.md) findings C2 (copy-paste), C3 (untrusted strings → paths), C7 (untested safety paths); [`08-gotchas.md`](../../08-gotchas.md) `G-014` sandbox order.
