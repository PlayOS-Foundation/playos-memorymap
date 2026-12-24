# 02 — Architecture

> **scope** boot flow, process model, IPC, storage, sandbox · **last-verified** 2026-12-24 ·
> **source of truth** `playos-spec/src/architecture.md`, `runtime-ipc.md`, `security-model.md`,
> and the code cited inline · **cost** ~1.5k tokens

## Boot flow

```
UEFI firmware
 └─ EFI/BOOT/BOOTX64.EFI          Linux EFI stub: kernel + embedded initramfs
     └─ kernel 7.4 (S83)
         └─ /init = playos-init    static musl PID 1
              ├─ mount proc/sys/dev/tmpfs/efivarfs
              ├─ find ESP, read boot.json → active A/B slot; pivot into squashfs rootfs
              ├─ find/mount playos-data → /data; create dirs; seed shipped games once
              ├─ start IPC: /run/playos/control.sock + compositor.sock
              ├─ spawn playos-compositor, wait for readiness
              ├─ spawn playos-shell (+ playos-overlay as needed)
              ├─ optionally playos-net (Wi-Fi); playos-ssh-bringup on the dev image
              └─ supervise, reap, restart per policy
```

Installer mode: kernel token `playos.mode=install`. Other tokens init honours:
`playos.live=1`, `playos.installed=1`, `playos.recovery`, `playos.renderer=pixman`,
`playos.noshell=1`, `playos.autostart=<game-id>`.

Boot medium is **declared on the compiled-in command line**, not detected: a stick boot and an
installed boot report the same invalid `BootCurrent`, and the stick does not exist yet at the
pivot decision (`init` boot-slot work, 2026-09-20).

## Process model

| Process | Binary | User | Notes |
|---|---|---|---|
| PID 1 | `/init` → `playos-init` | root | never exits on child failure |
| compositor | `/usr/bin/playos-compositor` | root | owns DRM/KMS and the Wayland session; must not exit |
| shell | `/usr/bin/playos-shell` | root | raylib UI; reads evdev directly |
| overlay | `/usr/bin/playos-overlay` | root | trusted in-game UI, pause menu, OSK rendering |
| **game** | `/data/games/<id>/<exe>` | **playos-game 1001:1001** | Landlock + seccomp + `NO_NEW_PRIVS`; groups `audio`, `render`, `input` |
| net bridge | `/usr/bin/playos-net` | root | supervised; reached only through `control.sock` (ADR-0012) |
| recovery | `playos-recovery` | root | GL-free `wl_shm` client, runs when the shell is the failure |
| installer | `playos-installer` (+ `playos-install-worker`) | root | **no-shell fallback only**; normally a shell-driven app (ADR-0010, S14.5) |

## IPC and protocols

| Surface | Path | Policy |
|---|---|---|
| Control | `/run/playos/control.sock` | `SOCK_SEQPACKET`, `0660 root:playos-trusted`, `SO_PEERCRED` (gid 1000 or uid 0) |
| Compositor control | `/run/playos/compositor.sock` | same policy |
| Wi-Fi bridge | `/run/playos/net/bridge.sock` | trusted clients only; uid 1001 gets `EACCES` |
| Wayland | `/run/playos/playos-0` | `WAYLAND_DISPLAY=playos-0` (`compositor.c:122`, set in `supervisor.c`) |
| Lifecycle | inherited fd | `PLAYOS_LIFECYCLE_FD`: `FOREGROUND`, `BACKGROUND`, `SUSPEND`, `RESUME`, `TERMINATE` |

Control frame: `"PLOS"` magic + LE32 length + JSON body with `"v": 1` and `"type"`.
Canonical definition: `playos-init/ipc/ipc.h`.

Wayland: private `playos-v1.xml` — `playos_manager_v1`, `playos_shell_v1`, `playos_overlay_v1`
(v2), `playos_text_v1` (OSK/text entry). Only `playos-trusted` clients may bind
`playos_manager_v1`. The canonical XML lives in `playos-runtime/protocols/`; every other copy
is a mirror and must stay byte-identical (`playos-tools/tools/sync-playos-protocol.sh`).

**Input delivery is not Wayland-native** (ADR-0013): the compositor's `wlr_scene` holds only a
background rect, `playos_overlay_v1::set_surface` ignores its argument, and the shell consumes
evdev directly. Touch and text travel through the compositor's broker, not `wl_touch` /
`zwp_text_input_v3`. Read ADR-0013 before writing a client that assumes otherwise.

## Storage

```
ESP (vfat, /EFI)     boot.json (active slot, strike counters), EFI/BOOT/BOOTX64.EFI,
                     playos-a/ playos-b/ payloads
playos-data (ext4)   /data: games/, saves/<id>/, cache/<id>/, config/, log/, ssh/,
                     screenshots/, downloads/, updates/, system/, profiles/, resources/
/ (squashfs)         read-only rootfs — persistent state must never live here
/run (tmpfs)         sockets, readiness marker, runtime state
```

Installed disks use five partitions (ESP, `playos-a`, `playos-b`, `misc`, `playos-data`);
live/installer USB media use a compact three-partition layout. Do not change the layout without
an ADR. Live and installed systems **share GPT names** — never resolve a partition by label
alone, and never derive a parent disk by stripping a trailing digit.

## The game sandbox

Applied in the child, before `exec`, in this order — see [`07-security.md`](07-security.md):

```
1. prctl(PR_SET_NO_NEW_PRIVS, 1)
2. Landlock default-deny allowlist        (while still root)
3. capability drop + setgroups(3) + setgid(1001) + setuid(1001)
4. seccomp-BPF deny-list                  (after setuid)
5. chdir(game_dir) + exec
```

The credential drop hard-fails the launch. Landlock/seccomp failures warn and continue.

## Read next

[`07-security.md`](07-security.md) for the trust model · [`ADRS.md`](ADRS.md) for why ·
[`08-gotchas.md`](08-gotchas.md) before debugging a session.
