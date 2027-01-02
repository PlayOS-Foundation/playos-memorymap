# playos-samples — reference games that define correct API usage

> **module** `playos-samples` · **install** nothing from this repo; packaged as games under
> `/data/games/<id>/` · **language** C99 + per-sample CMake, raylib 6.0 ·
> **last-verified** 2027-01-02 · **contract** `playos-spec/src/platform-api.md`, ADR-0006 ·
> **cost** ~1.5k tokens

## What it is

21 self-contained games and apps that consume `libplayos` and nothing else (including
local-only `galaga-psp`; `playos-samples/AGENTS.md:3` is current). They are the
executable form of the platform contract: if an API is awkward here, it is awkward for every
third-party developer. `sdk-reference`, `osk-demo`, `touch-demo` and `invaders` are acceptance
artefacts for specific sprints; `gl-wsi-demo`/`vulkan-wsi-demo` prove the raw GL/Vulkan WSI
contract (S56); `metracker` and `galaga-psp` are larger ports.

Each sample has its own `CMakeLists.txt` and `manifest.json`; there is no top-level build.

## Boundaries

- **Owns:** the canonical example of API usage and the SDK profile proofs.
- **Must never:** touch `/run/playos`, DRM/KMS, the compositor, or any internal header; block in
  `BACKGROUND`/`SUSPEND`; use a reserved button; rely on `WindowShouldClose()` for exit.
- **Does not own:** the API (platform-api), the build profiles (`playos-tools`), packaging
  (refdistro).

## Where it sits

```mermaid
graph LR
  SDK[playos-tools SDK] -->|toolchain, libs| SAMP[samples]
  API[libplayos] --> SAMP
  SAMP -->|manifest.json| RD[refdistro]
  RD -->|/data/games/id/bin/game| DEVICE[device]
  SAMP -.->|lifecycle fd| INIT[init]
```

## Entry points

- `sdk-reference/src/main.c:149` — the canonical minimal game: system, lifecycle, input, storage,
  logging, one animated scene.
- `osk-demo/src/main.c:20` — text entry: `playos_input_request_text()` / `poll_text()`.
- `audio-sine/src/main.c:92` — 440 Hz tone with lifecycle pause/resume.
- `touch-demo/src/main.c:7` — touch via raylib `GetTouchPosition()` (zero `libplayos` calls).
- `invaders/src/main.c` — the heaviest real API use (9 calls).

## Key files

| Sample | Role |
|---|---|
| `sdk-reference/` | canonical usage; validates device, desktop and emulator profiles |
| `osk-demo/`, `touch-demo/` | S17 acceptance: OSK and touch end-to-end |
| `audio-sine/`, `audio-module/` | audio references (sine, `.xm` streaming) |
| `controller-visualizer/` | pad state visualiser |
| `bunnymark/`, `bullet-hell/`, `background-scrolling/`, `colors-palette/`, `rotating-squares/` | rendering/perf demos |
| `cel-shading/`, `fog/`, `spotlight/` | shader references (`.vs`/`.fs`) |
| `invaders/` | full game loop, storage, audio |
| `gl-wsi-demo/`, `vulkan-wsi-demo/` | raw EGL/GLES3/GL46 and Vulkan 1.3 WSI clients, no raylib (S56) |
| `metracker/`, `galaga-psp/` | larger ports (S53, S39/S50–52 local-only) |
| `<sample>/manifest.json` | `id`, `executable: bin/game`, `api_version: 1`, `graphics`, `architecture` |

## Interfaces

**Exposes** nothing: no sockets, headers or protocol. It ships manifests and `bin/game`.

**Consumes**

- `libplayos` only (lifecycle, input, storage, system, logging, audio, text).
- Lifecycle pipe via `libplayos` (`PLAYOS_LIFECYCLE_FD`); saves through
  `playos_storage_get_saves_path()`.
- SDK env: `PLAYOS_SDK`, `PLAYOS_REFDISTRO`.

## Build, test, run

```sh
# canonical path: the SDK profiles, from inside the sample
export PLAYOS_SDK=/path/to/playos-tools/sdk
sdk/scripts/build-device.sh  sdk-reference     # musl, shippable bin/game
sdk/scripts/build-desktop.sh sdk-reference     # host window
PLAYOS_REFDISTRO=/path/to/playos-refdistro \
  sdk/scripts/build-emulator.sh sdk-reference  # device build in QEMU

# standalone host build against the sibling tree
cd rotating-squares
cmake -B build -DPLAYOS_PLATFORM_API_DIR=../../playos-platform-api -DRAYLIB_DIR=/path/to/raylib
cmake --build build                            # build/bin/game
```

No ctest anywhere in this repo.

## State and invariants

Most samples keep only `bool running/suspended`; `sdk-reference` has `ReferenceState g`
(`src/main.c:26-37`).

1. `libplayos` only — never the control socket, DRM or compositor internals.
2. `BACKGROUND`/`SUSPEND` must reach near-zero CPU: block in `playos_lifecycle_wait()` and skip
   rendering (`audio-sine/src/main.c:137`, `sdk-reference/src/main.c:183`).
3. `TERMINATE` is the only reliable exit; `WindowShouldClose()` is not fed by the PlayOS backend
   (`sdk-reference/src/main.c:184-189`).
4. B / SOUTH is not reserved — games may use it.
5. `manifest.json` must keep `executable: "bin/game"` and `api_version: 1`;
   `RUNTIME_OUTPUT_DIRECTORY` is `build/bin`.

## Traps and known gaps

- The repo's `AGENTS.md:3` still says "pre-implementation — repository scaffold only" and lists
  planned samples that were superseded. Nineteen are implemented.
- `touch-demo` includes only `raylib.h`: touch arrives through the raylib backend, not
  `playos_input` (that is the ADR-0013 consequence, not an oversight).
- `osk-demo` and `touch-demo` use fixed `InitWindow(1920,1080)` and pixel coordinates, against the
  "fractions of screen size" rule — copy `sdk-reference`, not those two, for layout.
- All 21 manifests except `vulkan-wsi-demo` (`"graphics": "vulkan"`) declare
  `"graphics": "gles3"`, including audio-only samples.
- `osk-demo`/`touch-demo` `printf` instead of `PLAYOS_LOG_*`.

## Where to change what

| Want to change | File |
|---|---|
| the canonical API example | `sdk-reference/src/main.c` |
| the OSK proof | `osk-demo/src/main.c` |
| the touch proof | `touch-demo/src/main.c` |
| a sample's identity/packaging | `<sample>/manifest.json` |
| add a sample | copy `sdk-reference/` (3 files) |

## Read next

[`../MODULES/platform-api.md`](../platform-api/index.md) · [`../MODULES/tools.md`](../tools/index.md) ·
[`../08-gotchas.md`](../../08-gotchas.md) `G-027` (a game that dies before presenting)
