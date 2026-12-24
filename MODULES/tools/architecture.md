# playos-tools — internal architecture

> **scope** internal structure, control/data flow, lifecycles, concurrency and ownership of the SDK build profiles and the two guard scripts · **last-verified** 2026-12-24 · **source of truth** `playos-tools/` (structure from the 2026-11-12 read; S57–S59 additions re-checked 2026-12-24) · **cost** ~1.5k tokens

The module has no long-running process: 56 tracked files of POSIX shell, CMake/pkg-config
scaffolding, starter templates and a small C perf header/test (S57–S59) that sit **between** a
game source tree and the artifacts it can become. The [`overview`](index.md) covers boundaries and interfaces; this page covers the inside — which file owns what, how control flows, and which seams the next feature will stress.

## Internal structure

Two disjoint halves. The **SDK** (`sdk/`) turns `game.c` + `manifest.json` into a runnable binary; the **guards** (`tools/`) keep two cross-repo contracts honest.

| Subsystem | Files | Owns |
|---|---|---|
| build profiles | `sdk/scripts/build-{device,desktop,emulator}.sh` | the three cmake invocations + post-build checks |
| toolchain | `sdk/cmake/playos-toolchain.cmake` | musl sysroot isolation, `PLAYOS_SDK` binding |
| pkg-config | `sdk/pkgconfig/{playos,raylib-playos}.pc` | `-lplayos`, `-lraylib -lm` for 0.3.0 |
| protocol sync | `tools/sync-playos-protocol.sh` | the 6 XML mirrors |
| deletion guard | `tools/check-large-deletions.sh` | >50 % and ≥100-line losses |

```mermaid
graph TD
  subgraph sdk["sdk/ — build profiles"]
    TC[cmake/playos-toolchain.cmake]
    PC[pkgconfig/*.pc]
    DEV[scripts/build-device.sh]
    DESK[scripts/build-desktop.sh]
    EMU[scripts/build-emulator.sh]
    TC --> DEV
    TC --> EMU
    PC -->|pkg-config| DESK
  end
  DEV -->|musl bin/game| SHIP[shippable artifact]
  DESK -->|glibc bin/game| WIN[host window]
  EMU -->|stage payload| PAY[game-payload/]
  PAY --> RUN[refdistro emulator-run.sh]
  subgraph guards["tools/ — guards"]
    SYNC[sync-playos-protocol.sh] -->|copy / --check| M[6 XML mirrors]
    GUARD[check-large-deletions.sh] -->|numstat| G[git diff]
  end
```

The two halves share nothing except the repo: the SDK scripts read `$PLAYOS_SDK`, the guards read only `$PWD` + `git`. That is deliberate — the guards must run even before the SDK is generated, which is exactly when a truncated `supervisor.c` would otherwise slip in (`G-034`).

## Control flow

Every build profile is the same four-act pipeline; only the cmake flags and the post-build destination differ. `build-device.sh` is the canonical shape:

1. bind `SDK="${PLAYOS_SDK:?…}"` and `SRC="${1:?…}"` (`build-device.sh:8-10`);
2. existence-check the toolchain binary before cmake (`:12-16`);
3. `cmake -S -B` with `-DCMAKE_TOOLCHAIN_FILE` (`:18-20`), then `cmake --build` (`:21`);
4. locate `bin/game` (fall back to `game`), `file` it, and **report** the ABI (`:27-34`).

`build-desktop.sh` swaps the toolchain for host `gcc` and passes `-DPLAYOS_PROFILE=desktop`, `-DPLAYOS_PLATFORM_API_DIR`, `-DRAYLIB_DIR` plus a baked `RPATH` (`build-desktop.sh:29-36`). `build-emulator.sh` is the only profile with a second phase — it stages the device artifact and hands it to refdistro:

```mermaid
sequenceDiagram
  participant U as developer
  participant E as build-emulator.sh
  participant C as cmake + toolchain
  participant R as refdistro/scripts/emulator-run.sh
  U->>E: PLAYOS_SDK=sdk ./build-emulator.sh game
  E->>E: REFDISTRO := $PLAYOS_REFDISTRO or $SDK/../../playos-refdistro
  E->>C: cmake --toolchain playos-toolchain.cmake
  C-->>E: bin/game (musl)
  E->>E: file $BIN (report-only)
  E->>E: stage bin/ + manifest.json + assets/resources to game-payload/
  E->>E: sed manifest.json to GAME_ID
  E->>R: exec bash emulator-run.sh --game-dir --game-id
  R-->>U: boots QEMU, verifies spawn+render, non-zero on failure
```

## State machines / lifecycles

There is no runtime state: every script is one-shot and stateless. The only "state machine" is the **artifact lifecycle**, identical for all three profiles:

`game.c` → *configure* → *build* → `bin/game` → *verify* (`file`) → [device/emulator: *stage*] → *run*.

The lifecycle is linear — no retry, no rollback — and the *verify* step is currently **report-only** (`build-device.sh:29-33`): a glibc binary passes *verify* and only fails at *run* on the device. `build-emulator.sh` is the exception that proves the rule: it hard-fails a missing binary (`:53-56`) because it is the only profile that then hands the artifact to another process which cannot report the problem helpfully.

## Concurrency and ownership

- No concurrency: each script is one shell process; `build-emulator.sh` ends in `exec` (`:76,78`), replacing itself with the runner rather than forking.
- The only shared mutable state is the filesystem: `build-emulator.sh` deletes and rebuilds `build/game-payload/` each run (`:62-63`) — no locks, safe only because it is a per-game staging dir.
- Ownership is a tree, not a graph: `sdk/cmake/playos-toolchain.cmake` is owned by the device/emulator profiles; `sdk/pkgconfig/*.pc` by the desktop profile; each guard owns its own contract (`MIRRORS` at `sync-playos-protocol.sh:25-32`, thresholds at `check-large-deletions.sh:20-21`).

## Invariants that shape the design

1. `PLAYOS_SDK` must point at `sdk/`, not the repo root (`playos-toolchain.cmake:3-7`) — yet the scripts disagree on what it means (see [`devquality.md`](devquality.md)).
2. The device ABI is musl; the check exists but does not enforce (`docs/sdk.md:96` vs `build-device.sh:29-33`).
3. One `game.c` builds for all three profiles — the scripts never fork source, only cmake flags.
4. The 6 XML mirrors are byte-identical to `playos-runtime/protocols/playos-v1.xml` — enforced only if someone runs `sync-playos-protocol.sh --check`.
5. Generated SDK payloads (`sdk/{toolchain,lib,include,desktop}`) are never committed.

## Where this design will bend

- **The `MIRRORS` list is manual** (`sync-playos-protocol.sh:25-32`): a new client repo or a moved path is silently not mirrored; divergence surfaces on-device. The first mirror feature will need discovery, not a hand-edited list.
- **`PLAYOS_SDK` is overloaded**: it names the repo in one header, the `sdk/` dir in the code, and "playos-sdk root" in another. Any new script inherits the ambiguity.
- **The verify step is report-only**: making device ABI a hard error (the top fix) will surface the mixed-binary pkg-config example (`docs/sdk.md:88-91`) that currently passes quietly.
- **No CI at all**: the two guards are dead code today; the first workflow has to decide which repos the guard runs against (see the `G-034` pre-commit-hook correction).
