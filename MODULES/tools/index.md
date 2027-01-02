# playos-tools — SDK, `playos` CLI and shared utilities

> **module** `playos-tools` · **install** nothing · **language** POSIX shell + CMake/pkg-config
> scaffolding, no compiled code · **last-verified** 2027-01-02 ·
> **contract** `playos-spec/src/platform-api.md`, `build-guide.md` · **cost** ~2.0k tokens

## What it is

The developer-facing toolchain glue (`playos-tools` HEAD/pin `912cbe2`): `sdk/bin/playos` +
`sdk/py/playos_cli` (stdlib Python CLI), 9 templates, 26 `playos` commands, an 18-tool SDK MCP
server, `.gpk`/store/publish/delta tooling, 17 docs, `playos-dev` CLI/MCP and the protocol
sync/deletion guards. Since Sprint 57 the SDK is layered: Platform Core
(`sdk/include`, `sdk/lib`, `sdk/pkgconfig`, `sdk/share/wayland-protocols`, toolchain) plus
optional frameworks (`sdk/frameworks/raylib/{include,lib,pkgconfig}` for device and
`frameworks/raylib/desktop` for host). `sdk/scripts/build-{device,desktop,emulator}.sh`
build the same `game.c` three ways; `sdk/cmake` + `sdk/pkgconfig` describe `libplayos` and
the system graphics stack to the build. Two utilities live here as well: the protocol-mirror
sync and the accidental-deletion guard that this repo's own commit was caught by.

The generated SDK payload under `sdk/{toolchain,lib,include,desktop,frameworks,share}` plus
the generated core `.pc` files is gitignored and produced by
`playos-refdistro/scripts/export-sdk.sh`; only the scaffolding (`cmake/`, `scripts/`,
`pkgconfig/playos.pc`, `docs/`) is committed. Procedure:
[`RECIPES/17-sdk-build.md`](../../RECIPES/17-sdk-build.md).

## Boundaries

- **Owns:** the three build profiles, the toolchain/pkg-config files, the mirror list, the
  deletion guard.
- **Must never:** hand-edit the generated SDK payload; copy protocol XML by hand; commit
  `sdk/toolchain`, `sdk/lib`, `sdk/frameworks`, `sdk/share` or generated core `.pc` files.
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
- `sdk/scripts/validate-templates.sh` — builds all starter templates (gl-wsi gles3/gl46/
  desktop, vulkan-wsi device + SPIR-V, raylib-game es3/gl43/desktop); called by `smoke.sh`.
- `sdk/cmake/PlayOSShaders.cmake` — host-only `playos_compile_spirv()` GLSL→SPIR-V helper
  (`glslangValidator`/`glslc`); used by `templates/vulkan-wsi`.
- `templates/{gl-wsi,vulkan-wsi,raylib-game}` — committed copyable starters with manifest/
  icon/README; device raylib uses pkg-config variants, desktop uses `RAYLIB_DIR`.
- `tools/sync-playos-protocol.sh` — copies the canonical XML to every mirror; `--check` for CI.
- `tools/check-large-deletions.sh` — flags any file losing >50 % and ≥100 lines.

## Key files

| Path | Role |
|---|---|
| `sdk/scripts/build-{device,desktop,emulator,smoke}.sh` | the three profiles + post-export verification |
| `sdk/scripts/validate-templates.sh` | builds/validates all starter templates |
| `sdk/cmake/PlayOSShaders.cmake` | host GLSL→SPIR-V helper (`glslangValidator`/`glslc`) |
| `templates/` | starter templates `gl-wsi`, `vulkan-wsi`, `raylib-game` |
| `docs/graphics.md` | capability matrix, limits and framework-porting guide |
| `sdk/cmake/playos-toolchain.cmake` | musl toolchain, sysroot-only search |
| `sdk/pkgconfig/playos.pc` | platform-only `-lplayos` (no raylib requirement); generated core graphics pcs sit beside it |
| `sdk/frameworks/raylib/` | optional raylib 6.0 framework: ES3 (`raylib-playos.pc`) + GL 4.3 core (`raylib-playos-gl43.pc`) device variants, host desktop under `desktop/` |
| `tools/sync-playos-protocol.sh:26` | the authoritative mirror list |
| `tools/check-large-deletions.sh:48` | reads numstat into a file, not a pipe |
| `docs/sdk.md` | the only real doc in the repo |

## Interfaces

**Exposes** — CLI scripts, core + framework `.pc` files, one toolchain file, shader helper
CMake module, starter templates.

**Consumes** — env `PLAYOS_SDK` (must point at `sdk/`, not the repo root),
`PLAYOS_REFDISTRO`, `PLAYOS_ALLOW_BIG_DELETE`, `PLAYOS_TEMPLATES_DIR`,
`PLAYOS_SPIRV_COMPILER`; `manifest.json` when staging the emulator payload;
`wayland-scanner` for the sync check; `glslangValidator`/`glslc` on the build host for Vulkan
SPIR-V. `pkg-config playos` must not be used for desktop builds (it points at musl core);
use `PLAYOS_PLATFORM_API_DIR` hints.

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
4. ABI frozen at `PLAYOS_API_VERSION 1`, `libplayos.so.0`, version 0.13.0.
5. Generated SDK payloads are never committed.

## Traps and known gaps

- `PLAYOS_SDK` must be the `sdk/` directory (`sdk/cmake/playos-toolchain.cmake:7`).
- The repo looks empty until `export-sdk.sh` runs; that is expected.
- Device builds isolate `pkg-config` with `PKG_CONFIG_LIBDIR=$SDK/pkgconfig` plus framework
  dirs on `PKG_CONFIG_PATH`; never point device builds at host pcs, and never expose musl
  `sdk/lib` to desktop links.
- All core `.pc` files must use `prefix=${pcfiledir}/..`; `../..` resolves to `playos-tools/`.
- `build-{device,desktop}.sh` accept extra CMake args after the build dir (e.g.
  `-DPLAYOS_GL_API=gl46`, `-DPLAYOS_RAYLIB_VARIANT=gl43`).
- Starter templates live under `templates/` (not generated `sdk/`); changing SDK layout
  requires updating both and running `validate-templates.sh` (also in `smoke.sh`).
- No shader compiler in the target image; Vulkan GLSL compiles on the host via
  `PlayOSShaders.cmake` (`glslang-tools` host package).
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

[SDK developer-experience feature page](../sdk/index.md) ·
[`../MODULES/samples.md`](../samples/index.md) · [`../RECIPES/08`](../../RECIPES/08-add-public-api-symbol.md) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-034` (truncated commit), `G-015` (mirrors)
