# playos-refdistro — internal architecture

> **scope** internal structure, install engine, standalone installer state machine, concurrency and
> ownership of the in-repo C programs in `playos-refdistro` · **last-verified** 2026-12-24 ·
> **source of truth** `playos-refdistro/src/` (re-read 2026-12-24; install-engine detail from
> 2026-11-12) · **cost** ~2k tokens

The module boundary, entry points and interfaces live in [`index.md`](index.md); this page is the
internal view — how the embedded programs are wired, the order an install runs, and where the design bends.

## Embedded programs, one install engine

Everything real sits in `src/`; the build system is only packaging — the installer is a clean
engine/front-end split, and the overlay/net/recovery/devd/update-fetch/boot programs are
self-contained. The dev companion (`playos-devd`, S30/S41–S45), internet-update fetch helper
(`playos-update-fetch`, S23.3) and the frozen boot manager (`playos-boot`, S46/ADR-0016) were
added after the 2026-11-12 review below.

| Group | Files | Responsibility |
|---|---|---|
| install engine | `src/playos-installer/install_lib.{c,h}` | 8-step destructive sequence as a `switch(step_index)`; owns mountpoints |
| format | `src/playos-installer/format.c` | `run_cmd` fork/exec of `mkfs`/`wipefs`/`blockdev`; libfdisk partition write; sysfs `disk_name_of` |
| disk scan | `src/playos-installer/disk.c` | sysfs + `/proc/partitions` enumeration, no udev; ignores loop/ram/zram/dm-/md/sr/fd and `removable` |
| boot/EFI | `src/playos-installer/efi.c` | write `BOOTX64-INSTALL.EFI` (preferred) else `BOOTX64.EFI`; `efibootmgr` best-effort |
| installer UI | `src/playos-installer/main.c` | raylib trusted client; `DISCOVERY→CONFIRM→INSTALLING→SUCCESS/ERROR`; direct evdev |
| worker | `src/playos-installer/worker.c` | screen-less front-end; env-driven; reports over the trusted socket |
| overlay | `src/playos-overlay/main.c`, `osk.c` | trusted in-game UI + OSK rendering |
| net | `src/playos-net/src/{main,wpa_bridge,profiles}.c` | Wi-Fi bridge daemon; JSON over `SOCK_SEQPACKET` |
| recovery | `src/playos-recovery/main.c` | GL-free `wl_shm` client (`stb_truetype` + evdev) |

## Control flow — shell-driven install

Normally the shell drives the install (ADR-0010): it asks init to start the worker, the worker runs
the engine one step at a time so the bar moves during the slow payload write, and nothing reboots on
completion.

```mermaid
sequenceDiagram
  participant SH as playos-shell
  participant IN as playos-init
  participant W as playos-install-worker
  participant E as install_lib engine
  participant T as format.c / efi.c
  SH->>IN: StartInstaller (control.sock)
  IN->>W: spawn worker (playos.mode=install)
  W->>W: PLAYOS_INSTALL_TARGET / PLAYOS_INSTALL_PAYLOAD from env
  loop 8 steps
    W->>W: report about-to-run step (progress)
    W->>E: playos_install_run_step(ctx)
    E->>T: run_cmd() fork/exec (mkfs / wipefs / blockdev)
    T-->>E: exit status + bounded 384-byte diag
    E-->>W: set step_error, advance step_index
    W->>IN: install_progress (trusted socket)
    IN-->>SH: relay → bar updates
  end
  W->>IN: install_complete (no reboot)
  SH->>SH: offer "Reboot now"
```

The callback/context seam is the point of the design: `install_lib` knows nothing about rendering or
trusted-socket transport — it reports through `log`/`progress` callbacks, and the front-end owns
seed-key policy via `resolve_seed_key`/`release_seed_key` (`install_lib.h:25-58`). The same engine
drives the GUI (`main.c`), the screen-less worker (`worker.c`) and headless auto mode.

## State machines

The standalone installer UI (used when there is no shell) is the outer machine; the engine's
`step_index` is a nested machine walking `0..PLAYOS_INSTALL_STEP_COUNT-1` (`8`) inside INSTALLING.

```mermaid
stateDiagram-v2
  [*] --> DISCOVERY
  DISCOVERY --> CONFIRM : target found
  CONFIRM --> DISCOVERY : back
  CONFIRM --> INSTALLING : A held 3s
  INSTALLING --> SUCCESS : engine 8/8
  INSTALLING --> ERROR : step_error set
  ERROR --> DISCOVERY : retry
  SUCCESS --> [*]
```

`playos_install_ctx_init` normalises `/dev/` once at the boundary (`install_lib.c:67-75`), so every
later step can assume a canonical path; `playos_install_run_step` runs exactly one `switch` case,
sets `ctx->step_error`/`ctx->step_name`, and only then advances `step_index` (`install_lib.c:99-141`).

## Concurrency and ownership

- **Worker / engine** — single-threaded; the engine is a pure state machine advanced one step per
  call, so the front-end reports progress *before* each slow step (`worker.c:87-108`); it owns
  `/mnt/efi`, `/mnt/payload`, `/mnt/payload-data` via `ensure_mountpoints()`.
- **net** — one `poll` loop over the listen fd, the wpa event fd and up to `MAX_CLIENTS 8` client
  fds (`net/main.c`); `g_stop` (`sig_atomic_t`) is the only signal hand-off.
- **recovery / overlay / installer UI** — each a single render/evdev loop over one state struct;
  direct evdev `poll` in the frame loop.

## Invariants that shape the design

1. Destructive work is a fixed 8-step sequence — no skip, and **no resume/idempotency across power
   loss**; a crash mid-format leaves a half-written partition table.
2. `format.c` zeroes the first 16 KiB *after* `wipefs` because `wipefs` does not probe squashfs
   (`hsqs` magic at offset 0) (`format.c:381-432`).
3. Partition path appends `p%d` when the parent name ends in a digit (`format.c:205-215`); the
   correct parent resolver is sysfs `disk_name_of` (`format.c:126-159`).
4. Only fixed disks are install targets — `removable != 0` is skipped (`disk.c`), excluding the boot USB.
5. net trust is `SO_PEERCRED` gid 1000 on `/run/playos/net/bridge.sock` (`net/main.c`).

## Where this design will bend

- **The hardcoded 8-step sequence** has no idempotency/resume; power-loss robustness means
  re-working the engine, not adding steps.
- **Three hand-rolled copies** of parent-disk derivation and of evdev/disk discovery already drift —
  see `issues.md` RD-01/RD-04.
- **Hand-rolled JSON** in `net` has no escaping helper; the first SSID with a `"` or `\` breaks the
  frame (`issues.md` RD-02).
- **`MAX_CLIENTS 8` + fixed frame buffer** in `net` caps concurrency and truncates long scan lists.
- **Per-glyph-per-frame malloc** in recovery's text path (`recovery/main.c:210`) will stutter under
  sustained menu use.

## Read next

[`devquality.md`](devquality.md) (grades + patterns) · [`issues.md`](issues.md) (defect ledger) ·
[`index.md`](index.md) (boundaries + entry points) · [`../10-build-system.md`](../../10-build-system.md) ·
[`../ADRS.md`](../../ADRS.md) ADR-0010/0012
