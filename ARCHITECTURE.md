# Architecture — how the modules fit, and in what order they run

> **scope** system context, boot, runtime topology, game lifecycle, IPC, storage, updates, build ·
> **last-verified** 2026-11-12 · **source of truth** `playos-spec/src/architecture.md`,
> `security-model.md`, `runtime-ipc.md`, plus the code reads behind [`MODULES/`](MODULES/README.md) ·
> **cost** ~3k tokens
>
> Per-module detail lives in [`MODULES/`](MODULES/README.md). This page is the shape of the whole:
> what talks to what, in what order, and what happens when a piece dies.

## 1. System context

Fourteen repositories, but only eight produce code. Everything converges on one image, and the
image is the product.

```mermaid
graph TD
  SPEC[playos-spec<br/>contracts, ADRs, sprints]
  subgraph runtime["runtime (on device)"]
    INIT[playos-init<br/>PID 1]
    COMP[playos-compositor]
    SHELL[playos-shell]
    OVL[playos-overlay]
    REC[playos-recovery]
    NET[playos-net]
    API[libplayos]
    RT[libplayos-trusted]
    GAME[games<br/>uid 1001]
  end
  subgraph build["build & distribution"]
    RD[playos-refdistro<br/>Buildroot image]
    SAMP[playos-samples]
    TOOLS[playos-tools<br/>SDK]
  end
  SPEC --> RD
  RD -->|packages| INIT
  RD -->|packages| COMP
  RD -->|packages| SHELL
  RD -->|packages| API
  RD -->|packages| SAMP
  TOOLS -->|SDK artifacts| SAMP
  SAMP -->|games| RD
  API --> GAME
  RT --> SHELL
  RT --> OVL
  RT --> REC
  INIT -->|supervises| COMP
  COMP --> SHELL
  COMP --> OVL
  COMP --> GAME
  INIT -->|sandbox + lifecycle| GAME
  INIT --> NET
  INIT --> REC
```

**Dependency rule:** `libplayos` is a leaf. Nothing under it may depend on the compositor, init or
the trusted library. `libplayos-trusted` is trusted-only and never linked into a game.

## 2. Boot sequence

Two stages of the same binary: the initramfs init pivots into the squashfs slot and re-execs
itself. The boot counter advances **exactly once**, on the first init.

```mermaid
sequenceDiagram
    autonumber
    participant FW as UEFI firmware
    participant K as kernel 6.12.103<br/>(EFI stub + embedded initramfs)
    participant I1 as /init (initramfs)
    participant I2 as /init (pivoted)
    participant C as compositor
    participant S as shell

    FW->>K: EFI/BOOT/BOOTX64.EFI
    K->>I1: exec /init
    I1->>I1: mount proc/sys/dev/tmpfs
    I1->>I1: find ESP, read boot.json, increment counter
    I1->>I1: pivot_root into playos-a/b squashfs
    I1->>I2: re-exec /init (counter untouched)
    I2->>I2: mount /data, create dirs, seed games once
    I2->>I2: start control.sock + compositor.sock
    I2->>C: spawn (XDG_RUNTIME_DIR, WAYLAND_DISPLAY=playos-0)
    C->>C: DRM/EGL init, GPU discovery
    C-->>I2: socket playos-0 ready (+ readiness file)
    I2->>S: spawn
    S->>C: connect, register_shell
    I2->>I2: thermal, net (if present), supervision loop
```

Failure exits: no ESP → recovery; repeated compositor failure → recovery; install mode →
`playos-installer`/shell installer instead of the normal session.

## 3. Runtime topology and trust zones

```mermaid
graph TD
  subgraph trusted["trusted — root"]
    INIT[playos-init PID 1]
    COMP[playos-compositor]
    SHELL[playos-shell]
    OVL[playos-overlay]
    NET[playos-net]
    REC[playos-recovery]
  end
  subgraph untrusted["untrusted — playos-game 1001"]
    GAME[game process]
  end
  subgraph kernel["kernel-enforced"]
    LL[Landlock default-deny]
    SC[seccomp deny-list]
    NNP[NO_NEW_PRIVS]
  end
  INIT -->|fork, drop, exec| GAME
  LL -.-> GAME
  SC -.-> GAME
  NNP -.-> GAME
  COMP -->|Wayland| GAME
  INIT -->|lifecycle fd| GAME
  GAME -.->|denied| INIT
```

Boundaries that are **enforced**: uid/gid, Landlock paths, seccomp, socket ownership and
`SO_PEERCRED` on `control.sock`/`bridge.sock`, DRM primary node ownership. Boundaries that are
**convention only today**: the `playos_manager_v1` role claim in the compositor (see `G-036`),
and manifest signatures (warn-only).

## 4. Game lifecycle

The shell is never destroyed; only visibility and focus move. The compositor refuses to show a
game until it commits a buffer, which is why a crashing game shows a shell, not a hang — unless it
dies *before* presenting, which is the case `G-027` covers.

```mermaid
stateDiagram-v2
    [*] --> ShellForeground
    ShellForeground --> Launching: shell sends LaunchGame
    Launching --> PendingFrame: init forks + sandboxes + execs
    PendingFrame --> GameForeground: first wl_buffer committed
    PendingFrame --> ShellForeground: exec failed (no frame ever)
    GameForeground --> Overlay: SYSTEM button (reserved, seat layer)
    Overlay --> GameForeground: B resumes
    Overlay --> ShellForeground: Quit (held A)
    GameForeground --> Background: BACKGROUND (overlay opens)
    Background --> GameForeground: RESUME
    GameForeground --> ShellForeground: TERMINATE or crash
    Background --> ShellForeground: TERMINATE or crash
    ShellForeground --> [*]
```

Lifecycle bytes travel over the inherited fd (`PLAYOS_LIFECYCLE_FD`):
`FOREGROUND`, `BACKGROUND`, `SUSPEND`, `RESUME`, `TERMINATE`. A non-cooperative game is
`SIGSTOP`ped instead of acked (`G-027`).

## 5. Request flows

**Launch.** The shell never forks.

```mermaid
sequenceDiagram
    autonumber
    participant S as shell
    participant I as init
    participant C as compositor
    participant G as game
    S->>I: control.sock LaunchGame{game_id}
    I->>I: read+validate manifest, resolve /data/games/<id>/
    I->>C: compositor.sock SetExpectedGame
    I->>G: fork → NO_NEW_PRIVS → Landlock → drop 1001 → seccomp → exec
    G->>C: connect, xdg_toplevel, first commit
    C->>C: GAME_FOREGROUND (first-frame rule)
    C-->>I: state change
    I-->>S: event stream (state, exit code)
```

**Suspend / power.** `Suspend` is fire-and-forget over `control.sock`; init sends the game
`SUSPEND`, then suspends the system. Wake resumes the session without restarting the game.

**Install.** The live USB installs itself (ADR-0010): the shell asks init to stop the session,
`playos-install-worker` writes the inactive slot, the shell draws progress from IPC, and a failure
returns to the shell rather than a stalled bar (`G-008`).

## 6. IPC surfaces

| Surface | Path | Type | Policy |
|---|---|---|---|
| Control | `/run/playos/control.sock` | `SOCK_SEQPACKET`, `"PLOS"` + LE32 + JSON | `0660 root:playos-trusted`, peer gid 1000 or uid 0 |
| Compositor | `/run/playos/compositor.sock` | same framing | init ↔ compositor only |
| Wi-Fi bridge | `/run/playos/net/bridge.sock` | JSON over seqpacket | trusted only; uid 1001 gets `EACCES` |
| Wayland | `/run/playos/playos-0` | private `playos-v1` | socket `0666`; roles claimed by protocol |
| Lifecycle | inherited fd | 1-byte events | per game, `PLAYOS_LIFECYCLE_FD` |

Frame: `magic "PLOS" | LE32 length | JSON {"v":1,"type":…}`. Canonical definitions:
`playos-init/ipc/ipc.h` (framing) and `playos-runtime/protocols/playos-v1.xml` (Wayland).
Everything else is a mirror — `G-015` is what happens when they drift.

## 7. Storage

```mermaid
graph LR
  subgraph esp["ESP (vfat)"]
    BJ[boot.json<br/>active slot + strikes]
    EFI[EFI/BOOT/BOOTX64.EFI]
    SA[playos-a/]
    SB[playos-b/]
  end
  subgraph data["playos-data (ext4, /data)"]
    GAMES[games/id/bin/game]
    SAVES[saves/id 0700 1001]
    CACHE[cache/id 0700 1001]
    LOG[log/ append-only]
    CFG[config/ screenshots/ updates/]
  end
  ROOT[/ squashfs read-only/]
  ROOT -.->|never written| DATA
```

`/data` survives A/B updates; nothing persistent lives in the image. Installed disks use five
partitions (ESP, `playos-a`, `playos-b`, `misc`, `playos-data`); live USB media use three — slot B
is created on the target at install (ADR-0010). Live and installed systems share GPT **names**, so
never resolve a partition by label alone (`G-004`).

## 8. Update and rollback

```mermaid
sequenceDiagram
    autonumber
    participant S as shell
    participant I as init
    participant E as ESP (boot.json)
    participant SL as inactive slot
    S->>I: ApplyUpdate(/data/updates/x.playosb)
    I->>I: verify HMAC-SHA256 (dev key), read header
    I->>SL: write squashfs
    I->>E: active = other slot, strikes = 0, health = pending
    I-->>S: progress / done
    Note over I,E: on next boot
    I->>E: increment boot_count
    I->>I: health check (compositor + shell reach loop)
    alt healthy
        I->>E: health = good, strikes = 0
    else boot_count ≥ 3 and not good
        I->>E: active = previous slot (rollback)
    end
```

Production keys (HSM, dm-verity) are post-MVP; the committed key is a dev key.

## 9. Build pipeline

```mermaid
flowchart LR
  LOCK[versions.lock] --> A
  subgraph A["Stage A — Buildroot"]
    A1[defconfig] --> A2[toolchain]
    A2 --> A3[kernel + packages]
    A3 --> A4[rootfs.squashfs + bzImage]
  end
  A4 --> B
  subgraph B["Stage B — image scripts"]
    B1[gen-*-usb-image.sh] --> B2[GPT: ESP, playos-a, playos-data]
  end
  B2 --> C
  subgraph C["Stage C — run / flash"]
    C1[qemu boot + pivot check]
    C2[dd to USB]
  end
```

Every `make <target>-build` reconfigures the defconfig, `-dirclean`s all local packages, then
builds — which is why a stale binary in an image usually means a stale image, not a stale build
(`G-006`).

## 10. What happens when a piece dies

| Failure | Consequence | Recovery |
|---|---|---|
| game crashes | shell regains foreground; session intact | relaunch |
| game dies **before first frame** | no buffer ever committed — session appears hung | `G-027`: reboot recovery |
| shell crashes | init restarts it (~250 ms); compositor releases the role | automatic |
| compositor crashes | DRM master lost; restarting does not restore the session reliably | `G-028`: reboot |
| init would exit | impossible by design — PID 1 never returns | — |
| boot loops 3× | init rolls the active slot back | automatic |
| no DRM device at all | no compositor, so no shell | open gap: recovery still needs a text UI |

## 11. Where to go next

- Per-module detail: [`MODULES/`](MODULES/README.md)
- Why a decision exists: [`ADRS.md`](ADRS.md)
- A specific symptom: [`INTENTS.md`](INTENTS.md)
- One sprint's evidence: [`05-sprint-status.md`](05-sprint-status.md)
