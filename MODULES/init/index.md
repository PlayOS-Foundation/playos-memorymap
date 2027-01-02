# playos-init — PID 1: boot, pivot, IPC, supervision, sandbox

> **module** `playos-init` · **install** `/init` · **language** C99 + CMake, static musl ·
> **runs as** root, PID 1 · **last-verified** 2027-01-02 ·
> **contract** `playos-spec/src/architecture.md`, `security-model.md`, `runtime-ipc.md` ·
> **cost** ~1.9k tokens

## What it is

The first process on the device and the only one that never exits. It mounts the virtual
filesystems, finds the ESP, reads `boot.json`, pivots into the active squashfs slot, mounts
`/data`, serves the control sockets, then spawns and supervises everything else — including
the game sandbox.

105 tracked files (~18.8k lines of C/headers; adds profile scoping, update v3/policy, time
sync, dev-env and version helpers since the 2026-11-12 read). **No linker dependencies at all**: libc + raw syscalls only
(`mount`, `reboot`, `prctl`, `poll`, `socket`, `SO_PEERCRED`, Landlock, seccomp). It cannot use
`getgrnam`, NSS or shared libraries; that constraint drives several designs below.

## Boundaries

- **Owns:** boot order, the A/B slot and strike counters, `/data` discovery, process supervision
  and restart policy, the control/compositor sockets, game launch and the sandbox, updates,
  thermal policy, shutdown/suspend.
- **Must never:** exit or return from `main()`; exec a game without dropping credentials; let a
  live/USB boot mutate the installed slot's counters; link a shared library.
- **Does not own:** rendering (compositor), UI (shell), the wire format's *meaning* (spec), the
  Wayland protocol (runtime repo).

## Where it sits

```mermaid
graph LR
  FW[UEFI] --> INIT[playos-init<br/>PID 1]
  INIT -->|spawn + supervise| COMP[compositor]
  INIT -->|spawn| SHELL[shell]
  INIT -->|spawn on demand| OVL[overlay]
  INIT -->|spawn on demand| NET[playos-net]
  INIT -->|spawn on demand| REC[recovery]
  INIT -->|fork + sandbox| GAME[game<br/>uid 1001]
  INIT -.->|reads| BOOT[(ESP/boot.json)]
  INIT -.->|mounts| DATA[(/data)]
  SHELL -->|control.sock| INIT
  OVL -->|control.sock| INIT
  COMP -->|compositor.sock| INIT
  GAME -.->|lifecycle fd only| INIT
```

## Entry points

- `src/main.c:149` — `main()`: state init, virtual mounts, cmdline decisions, udev, ESP + boot
  counting, pivot, `/data`, IPC servers, thermal/net, spawn compositor → shell, then the loop.
- `src/main.c:468` — the `for(;;)` supervision loop: autostart, IPC poll, non-blocking recovery
  watch, zombie reap, 1 Hz thermal/lifecycle tick.
- `src/supervisor.c:539` — compositor spawn; sets `XDG_RUNTIME_DIR`, `WAYLAND_DISPLAY=playos-0`,
  `PLAYOS_BACKEND=drm` for the child.
- `src/ipc_handler.c:309` — control-socket dispatch (status, launch, install, rollback, network
  relay…).
- `ipc/ipc.h:23` — the wire contract: magic `0x504C4F53` (`"PLOS"`), 64 KiB body, protocol v1.

## Key files

| Path | Role |
|---|---|
| `ipc/ipc.h` | **canonical** control-socket contract (framing, message types, lifecycle bytes) |
| `src/main.c` | boot sequence + supervision loop |
| `src/supervisor.c` | fork/exec, restart policy, game launch and lifecycle (~3.3k lines; manifest buffer around `:2862`) |
| `src/ipc_handler.c` | request dispatch + events back to the shell |
| `include/playos-init/init.h` | `struct playos_init_state`, restart/timeout constants |
| `src/security/` | `sandbox.c`, `landlock.c`, `seccomp_filter.c`, `manifest_verify.c`, `ed25519.c` |
| `src/mount.c` | virtual FS, GPT lookup, cmdline flags, boot-medium detection, squashfs pivot |
| `src/boot_slot.c` | `boot.json` read/write/increment/rollback/mark-good |
| `src/update.c` | `.playosb` apply (HMAC-SHA256, dev key) |
| `src/thermal.c`, `src/shutdown.c`, `src/logging.c` | perf profile, power/suspend, boot marks |

## Interfaces

**Exposes**

- `/run/playos/control.sock` — `SOCK_SEQPACKET`, `0660 root:playos-trusted`, peer must be gid
  1000 or uid 0 (`ipc/ipc_server.c:81` hardcodes the gid — see traps).
- `/run/playos/compositor.sock` — init ↔ compositor coordination.
- `/run/playos/net/` — relay directory for `playos-net`.
- Env for children: `XDG_RUNTIME_DIR`, `WAYLAND_DISPLAY`, `PLAYOS_BACKEND`, `PLAYOS_LIFECYCLE_FD`,
  `PLAYOS_GAME_ID`, `PLAYOS_{SAVE,CACHE}_PATH`, `PLAYOS_RECOVERY`, `PLAYOS_INSTALL_*`.
- Logs: `/data/log/{init,boot-marks,audio-debug}.log` (append-only across boots).

**Consumes**

- Kernel cmdline: `playos.mode=install`, `playos.install.auto`, `playos.recovery`,
  `playos.live=1`, `playos.installed=1`, `playos.data_uuid=`, `playos.renderer=`,
  `playos.noshell`, `playos.autostart=<id>`.
- Files: `/EFI/playos/boot.json`, `/data/config/thermal.json`, `/data` Wi-Fi profiles.
- Socket: `/run/playos/net/bridge.sock` (relays network requests to `playos-net`).

## Build, test, run

```sh
cd playos-init
cmake -B build -DBUILD_TESTS=ON && cmake --build build
ctest --test-dir build --output-on-failure    # 20 tests: init_state boot_media hwmon_names perf_profile device_profile time_sync suspend_util net_health hwpolicy storage cmdline boot_slot update_v3 version update_policy dev_env profiles store_seed security session
```

Run it only as PID 1 (QEMU or device). There is no host-runnable mode.

## State and invariants

One `struct playos_init_state g_state` (`src/main.c:39`, type at
`include/playos-init/init.h:94`); no other global mutable state.

1. PID 1 must never exit — the loop is `for(;;)`, tail marked unreachable (`src/main.c:606`).
2. Credential drop to 1001 **hard-fails** the launch; Landlock/seccomp warn and continue
   (`include/playos-init/security.h:44-46`).
3. The boot counter advances exactly once — first init only, never the exec'd second init
   (`src/main.c:295-305`).
4. A live/USB boot must not touch the installed slot's `boot.json` (`src/main.c:299-305`).
5. Games are never in `video`/`drm`; the primary DRM node stays root-only
   (`include/playos-init/security.h:33-35`).
6. Manifest signature is warn-only and never blocks a launch (`security.h:97-99`).

## Traps and known gaps

- `README.md:30` says `WAYLAND_DISPLAY=wayland-0`; the code sets `playos-0` in every spawn
  (`src/supervisor.c:540,767,807,850,944,1812`).
- `README.md:36` describes a polled `/run/playos/compositor-ready`; the code now connect-probes
  the Wayland socket (`src/main.c:120-147`). The compositor still writes the file.
- `ipc/ipc.h:274` documents a `getgrnam()` peer check; the implementation hardcodes gid 1000
  (`ipc/ipc_server.c:81`) because static musl cannot resolve group names.
- Installer mode must **skip the ESP mount**, or `mkfs`/`fdisk` on the target fail "busy"
  (`src/main.c:243-247`).
- `test_security` skips its seccomp half when the host refuses `prctl(PR_SET_SECCOMP)`; that half
  is only exercised in QEMU or on device.

Related: [`../08-gotchas.md`](../../08-gotchas.md) `G-014` (sandbox order), `G-004` (live vs
installed boot), `G-007` (installer release).

## Where to change what

| Want to change | File |
|---|---|
| add/rename an IPC message type | `ipc/ipc.h` + `src/ipc_handler.c` |
| spawn or supervise a process | `src/supervisor.c` + constants in `include/playos-init/init.h` |
| reorder boot | `src/main.c` |
| partition discovery / pivot | `src/mount.c` |
| sandbox allowlist / deny-list | `src/security/landlock.c`, `seccomp_filter.c` |
| A/B slot or update apply | `src/boot_slot.c`, `src/update.c` |

## Read next

[`../02-architecture.md`](../../02-architecture.md) · [`../07-security.md`](../../07-security.md) ·
[`../10-build-system.md`](../../10-build-system.md) · [`../RECIPES/01`](../../RECIPES/01-run-host-tests.md)
