# playos-tools — SDK profiles and the two shared utilities

> **module** `playos-tools` · **install** nothing · **language** POSIX shell + CMake/pkg-config
> scaffolding, no compiled code · **last-verified** 2026-11-12 ·
> **contract** `playos-spec/src/platform-api.md`, `build-guide.md` · **cost** ~1k tokens

## What it is

The developer-facing toolchain glue. `sdk/scripts/build-{device,desktop,emulator}.sh` build the
same `game.c` three ways; `sdk/cmake` + `sdk/pkgconfig` describe `libplayos` and raylib to the game's
build. Two utilities live here as well: the protocol-mirror sync and the accidental-deletion guard
that this repo's own commit was caught by.

15 tracked files, ~980 lines. It installs nothing and has no build of its own — the SDK payload
under `sdk/{toolchain,lib,include,desktop}` is generated, gitignored, and produced by
`playos-refdistro/scripts/export-sdk.sh`.

## Boundaries

- **Owns:** the three build profiles, the toolchain/pkg-config files, the mirror list, the
  deletion guard.
- **Must never:** hand-edit the generated SDK payload; copy protocol XML by hand; commit
  `sdk/toolchain` or `sdk/lib`.
- **Does not own:** the ABI (`platform-api`), the images (`refdistro`), the XML
  (`playos-runtime`).

## Where it sits

```mermaid
graph LR
  RD[refdistro export-sdk.sh] -->|generates| SDK[sdk/toolchain lib include]
  SDK -->|PLAYOS_SDK| SCR[sdk/scripts/*.sh]
  SCR -->|musl/glibc artifacts| GAME[game bin/game]
  RT[playos-runtime XML] -->|canonical| SYNC[tools/sync-playos-protocol.sh]
  SYNC -->|6 mirrors| MIR[(compositor, shell, refdistro…)]
  GAME -->|manifest| RD
```

## Entry points

- `sdk/scripts/build-device.sh` — musl cross build; asserts the ABI with `file`.
- `sdk/scripts/build-desktop.sh` — host glibc window build.
- `sdk/scripts/build-emulator.sh` — device build, stages `/data/games/<id>/`, boots via
  `refdistro/scripts/emulator-run.sh`.
- `tools/sync-playos-protocol.sh` — copies the canonical XML to every mirror; `--check` for CI.
- `tools/check-large-deletions.sh` — flags any file losing >50 % and ≥100 lines.

## Key files

| Path | Role |
|---|---|
| `sdk/scripts/build-{device,desktop,emulator}.sh` | the three profiles |
| `sdk/cmake/playos-toolchain.cmake` | musl toolchain, sysroot-only search |
| `sdk/pkgconfig/playos.pc`, `raylib-playos.pc` | `-lplayos`, `-lraylib -lm` for 0.3.0 |
| `tools/sync-playos-protocol.sh:26` | the authoritative mirror list |
| `tools/check-large-deletions.sh:48` | reads numstat into a file, not a pipe |
| `docs/sdk.md` | the only real doc in the repo |

## Interfaces

**Exposes** — CLI scripts, two `.pc` files, one toolchain file.

**Consumes** — env `PLAYOS_SDK` (must point at `sdk/`, not the repo root),
`PLAYOS_REFDISTRO`, `PLAYOS_ALLOW_BIG_DELETE`; `manifest.json` when staging the emulator payload;
`wayland-scanner` for the sync check.

## Build, test, run

```sh
cd playos-tools
# nothing to build; no ctest
tools/sync-playos-protocol.sh --check      # CI: mirrors match canonical XML
tools/check-large-deletions.sh             # HEAD~1..HEAD
tools/check-large-deletions.sh --staged    # staged set
```

## State and invariants

Stateless scripts.

1. All 6 mirror copies of `playos-v1.xml` stay byte-identical to
   `playos-runtime/protocols/playos-v1.xml`.
2. Device binaries are musl-linked (`ld-musl-x86_64.so.1`), never glibc.
3. One `game.c` builds for all three profiles — no source forks.
4. ABI frozen at `PLAYOS_API_VERSION 1`, `libplayos.so.0`, version 0.3.0.
5. Generated SDK payloads are never committed.

## Traps and known gaps

- `PLAYOS_SDK` must be the `sdk/` directory (`sdk/cmake/playos-toolchain.cmake:7`).
- The repo looks empty until `export-sdk.sh` runs; that is expected.
- Add a new mirror only to the `MIRRORS` list (`sync-playos-protocol.sh:26`) — never copy by hand.
- `--check` fails on `wayland-scanner` **warnings**, not just errors.
- **Correction (2026-11-12):** `08-gotchas.md` `G-034` claimed this guard is installed as a
  pre-commit hook in *every* PlayOS repo. There is no installer; only some repos have the hook
  (this map and `playos-init` do). The trap stands, the claim is fixed.
- The repo's own `AGENTS.md`/`README.md` describe packaging, `.gpk`, project templates and
  deployment tooling that do not exist yet.

## Where to change what

| Want to change | File |
|---|---|
| add/remove a protocol mirror | `tools/sync-playos-protocol.sh` |
| device build flags/sysroot | `sdk/cmake/playos-toolchain.cmake`, `sdk/scripts/build-device.sh` |
| pkg-config version/flags | `sdk/pkgconfig/playos.pc` |
| desktop profile | `sdk/scripts/build-desktop.sh` |
| emulator staging/args | `sdk/scripts/build-emulator.sh` |

## Read next

[`../MODULES/samples.md`](../samples/index.md) · [`../RECIPES/08`](../../RECIPES/08-add-public-api-symbol.md) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-034` (truncated commit), `G-015` (mirrors)
