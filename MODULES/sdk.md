# PlayOS SDK — developer and AI-agent experience

> **module** cross-cutting: `playos-tools/sdk` + SDK docs/templates/skills + packaging/deploy
> tooling · **last-verified** 2026-12-24 · **source of truth**
> `playos-spec/src/sprints/Sprint-90.md`–`Sprint-95.md` and `playos-tools/docs/sdk.md` ·
> **cost** ~1.8k tokens

## What it is

The PlayOS SDK is the layered build surface for third-party games and demos:
Platform Core (musl toolchain, `libplayos`, system graphics/audio headers/libs and
`pkg-config`, Wayland protocols, CMake) plus optional raylib 6.0 framework variants.
`playos-tools/sdk` is generated from a Buildroot output by
`playos-refdistro/scripts/export-sdk.sh`; templates live in `playos-tools/templates/`.

## Current state (review 2026-12-24)

**Solid build layer**
- `sdk/scripts/build-{device,desktop,emulator}.sh` build one project for all three
  profiles; `smoke.sh` and `validate-templates.sh` validate pkg-config isolation, musl ABI,
  raw GL/Vulkan and raylib ES3/GL43/desktop template builds.
- `sdk/cmake/PlayOSShaders.cmake` compiles Vulkan GLSL → SPIR-V on the build host.
- `sdk/perf/playos_perf.h` provides optional frame telemetry; platform ABI is
  `PLAYOS_API_VERSION 1`, `libplayos.so.0` 0.3.0.
- Device dev tooling (`playos-dev` CLI/MCP + `playos-devd`) handles hot-swap, screenshots,
  logs, profiling, suites and input injection; canonical skills live in
  `playos-refdistro/.kimi-code/skills/`.

**Missing developer-experience layer**
- No unified `playos` CLI (`templates/new/validate/build/run/test/doctor`); scripts require
  manual `PLAYOS_SDK`/paths and duplicate pkg-config/profile setup.
- `.gpk` packaging/store tooling is specified in `playos-spec/src/package-format.md` and
  `store-tooling.md` but **not implemented**; root `playos-tools/AGENTS.md`/README mention
  packaging/templates/deployment that do not all exist.
- No SDK distribution bundle/version manifest: release publishes only
  `sdk-headers.tar.gz`; a third-party developer needs a full Buildroot output to export the
  SDK. No SDK ↔ image/API/raylib/Mesa compatibility matrix.
- Device game deployment is manual `tar | ssh` into `/data/games/<id>`; `playos-dev games`
  only lists/launches/terminates. No atomic deploy op or SDK deploy/run/log loop.
- Docs are reference-heavy (`docs/sdk.md`, `docs/graphics.md`) with no quickstart, task-based
  API cookbook, package/deploy guide or troubleshooting; `graphics.md` evidence cites Mesa
  26.1.6 while S84 ships Mesa 26.3.2/kernel 7.4; `sdk-reference` evidence is dated
  2026-09-22.
- Agent readiness has drift: the canonical `playos-raylib` skill checks removed pre-Sprint-57
  paths (`$SDK/include/raylib.h`, `$SDK/lib/libraylib.so`, `$SDK/desktop/raylib/...`) and its
  bundled template CMake is stale; there is no generic `playos-sdk` skill, no JSON/exit-code
  contract on SDK commands, and no SDK CI workflow in `playos-tools`.
- Templates are either minimal (`raylib-game`, 129 lines) or huge reference clients
  (`gl-wsi` 758, `vulkan-wsi` 1303); no rich copyable starter covering saves/audio/assets/
  input/lifecycle/perf/package metadata, and no C++/FFI/engine-guided examples.

## Target design

```text
sdk/bin/playos (stdlib Python) + sdk/py/playos_cli
  templates/ new/ validate/ build/ run/ test/ doctor/ sdk info
        │
        ├─ templates/ (canonical: raylib-game, raylib-2d-starter, gl-wsi, vulkan-wsi)
        ├─ standalone SDK bundle: playos-sdk-<ver>-linux-x86_64.tar.xz
        │    + sdk-manifest.json / checksums / docs / templates / CLI
        ├─ playos pkg package|verify|inspect + static store tooling (.gpk GPK1)
        └─ dev loop: playos deploy/run/logs --host <ally> via playos-dev/playos-devd
```

- **Truth gate first:** docs/skills/CI must match the actual tree; no pre-57 paths or
  nonexistent commands.
- **One CLI contract:** identical profile/env behavior, `--json` + stable exit codes for
  agents; existing scripts remain compatible.
- **Standalone distribution:** bundle contains toolchain/libs/headers/pc/CLI/templates/docs
  and a version manifest derived from the image/build-info; works extracted outside the
  workspace.
- **Packaging:** deterministic `.gpk` (`GPK1` + canonical JSON + Merkle + Ed25519) with
  verify-first install and static store workflow; no production/runtime install claim until
  a later device client sprint.
- **Dev deploy:** dev-image `playos-devd` atomic install under `/data/games/<id>` with
  validation/save safety/rollback; SDK skills use it instead of manual SSH tar.
- **Content/agent maturity:** guided quickstart, cookbook/API/porting/CI docs, rich starter,
  C++ compatibility check, current skills + MCP/JSON coverage and an agent-path smoke test.

## Sprint path (Lane M)

| Sprint | Outcome | Repos |
|---|---|---|
| [Sprint 90](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-90.md) | SDK truth/docs/skills + lightweight verification CI | `playos-tools`, `playos-refdistro` |
| [Sprint 91](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-91.md) | Unified `playos` CLI + project scaffolding/validation | `playos-tools` |
| [Sprint 92](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-92.md) | Standalone versioned SDK bundle, manifest, checksums, release integration | `playos-refdistro`, `playos-tools` |
| [Sprint 93](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-93.md) | Deterministic `.gpk` packaging/signing + static store/publish | `playos-tools`, `playos-spec` |
| [Sprint 94](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-94.md) | Dev device atomic deploy/run/log loop (devd + CLI) | `playos-refdistro`, `playos-tools` |
| [Sprint 95](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-95.md) | Rich starters, API cookbook/porting/CI docs, C++/FFI, agent integration | `playos-tools`, `playos-samples`, `playos-refdistro` |

Dependency order: S90 → S91 → S92/S93 (may overlap) → S94 → S95. Independent of product
lanes (S27/S25/S26/S24) and device-profile lane (S86–S89); parallel-safe.

## Where to change what

| Task | File / owner |
|---|---|
| SDK guide / graphics matrix / quickstart | `playos-tools/docs/` |
| Build profiles / pkg-config / shader helper | `playos-tools/sdk/{scripts,cmake,pkgconfig}` |
| Unified CLI/scaffolding | `playos-tools/sdk/{bin,py,tests}` + `templates/` |
| SDK export/bundle/release artifacts | `playos-refdistro/scripts/export-sdk*.sh`, `.github/workflows/release.yml` |
| `.gpk` package/store tooling | `playos-tools/sdk/py/playos_cli/` + `playos-spec/src/{package-format,store-tooling}.md` |
| Device deploy loop | `playos-refdistro/src/playos-devd/main.c`, `playos-tools/tools/playos-dev/` |
| Agent skills / shims | `playos-refdistro/.kimi-code/skills/{playos-sdk,playos-raylib,rogallydeveloper}/` + `~/.kimi-code/skills/` |
| SDK CI | `playos-tools/.github/workflows/sdk-verify.yml` |

## Validation and gaps

- Current validation is build-focused: `smoke.sh`/`validate-templates.sh` prove template
  builds but not runtime, packaging, deployment, docs command truth or agent workflows.
- The lane closes those gaps; track start/status in [`../STATUS.md`](../STATUS.md) and each
  sprint Result. Do not claim `.gpk`/CLI/deploy features before their sprint lands.
- See `playos-tools/AGENTS.md` (repo rules), `playos-refdistro/.kimi-code/skills/` (canonical
  agent procedures), and `playos-spec/src/sprints/roadmap.md` Lane M.
