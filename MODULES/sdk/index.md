# PlayOS SDK — developer and AI-agent experience

> **module** cross-cutting: `playos-tools/sdk` + SDK docs/templates/skills + packaging/deploy tooling · **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/Sprint-90.md`–`Sprint-95.md`, `Sprint-122.md`–`Sprint-132.md`, `sdk-lockfile.md`, `sdk-desktop-shim.md`, ADR-0026, and `playos-tools/docs/sdk.md` · **cost** ~2.8k tokens

> **SDK pages:** this overview (what it is, sprint path, where to change what, gaps) · [Current state](current-state.md) (detailed build/SDK/CLI/packaging/deploy/agent status) · [Target design](target-design.md) (layered surface and invariants).

## What it is

The PlayOS SDK is the layered build surface for third-party games and demos:
Platform Core (musl toolchain, `libplayos`, system graphics/audio headers/libs and
`pkg-config`, Wayland protocols, CMake) plus optional frameworks: raylib 6.0 variants and
the SDL3 3.4.20 framework with its runtime closure + header-only cglm 0.9.7 (S105) and the
static `playos_sdl` bridge (`libplayos_sdl.a` + `playos-sdl.pc`: libplayos input → SDL
virtual gamepad, lifecycle/SIGTERM, hints/XDG storage; S106). Device builds also support
Meson projects (S105).
`playos-tools/sdk` is generated from a Buildroot output by
`playos-refdistro/scripts/export-sdk.sh`; nine canonical templates live in `playos-tools/templates/` (`gl-wsi`, `vulkan-wsi`,
`raylib-game`, `raylib-2d-starter`, `raylib-recipe`, `cpp-game`, `sdl3-game`, `rust-game`,
`zig-game`). Current facts (2027-01-02): `playos-tools` HEAD/pin `912cbe2`; `libplayos` 0.13.0
(API v1 minor 13); 26 CLI commands; 18 SDK MCP tools; 18 test modules / 224 tests;
`tools/check-sdk-docs.sh` 842 checks.
The SDL3 porting path and Taisei worked example are on the cross-cutting
[sdl3-porting](../sdl3-porting.md) page; the playbook is
`playos-tools/docs/sdl3-porting.md`.

## Where to change what

| Task | File / owner |
|---|---|
| SDK guide / graphics matrix / quickstart | `playos-tools/docs/` |
| Build profiles / pkg-config / shader helper / Meson | `playos-tools/sdk/{scripts,cmake,meson,frameworks-src,pkgconfig}` |
| Unified CLI/scaffolding/contract checks/CI init/workbench/emulator | `playos-tools/sdk/{bin,py,tests}` + `templates/` + `tools/playos-dev/` |
| SDK export/bundle/release artifacts | `playos-refdistro/scripts/export-sdk*.sh`, `.github/workflows/release.yml` |
| `.gpk` package/store tooling | `playos-tools/sdk/py/playos_cli/` + `playos-spec/src/{package-format,store-tooling}.md` |
| Device deploy loop | `playos-refdistro/src/playos-devd/main.c`, `playos-tools/tools/playos-dev/` |
| Agent skill | `playos-skills` repo (`skills/playos/SKILL.md` + `references/`), installed at `~/.kimi-code/skills/playos/` |
| SDK CI | `playos-tools/.github/workflows/sdk-verify.yml` |

## Validation and gaps

- Current validation is build-focused: `smoke.sh`/`validate-templates.sh` prove template
  builds but not runtime, packaging, deployment, docs command truth or agent workflows.
- The lane closes those gaps; track start/status in [`STATUS.md`](../../STATUS.md) and each
  sprint Result. Do not claim `.gpk`/CLI/deploy features before their sprint lands.
- See `playos-tools/AGENTS.md` (repo rules), `playos-skills/skills/playos/` (canonical
  agent procedures), and `playos-spec/src/sprints/roadmap.md` Lane M.

## Sprint path (Lane M)

| Sprint | Outcome | Repos |
|---|---|---|
| [Sprint 90](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-90.md) | SDK truth/docs/skills + lightweight verification CI — **done 2026-12-26** | `playos-tools`, `playos-refdistro` |
| [Sprint 91](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-91.md) | Unified `playos` CLI + project scaffolding/validation — **done 2026-12-26** | `playos-tools` |
| [Sprint 92](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-92.md) | Standalone versioned SDK bundle, manifest, checksums, release integration — **done 2026-12-26** | `playos-refdistro`, `playos-tools` |
| [Sprint 93](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-93.md) | Deterministic `.gpk` packaging/signing + static store/publish — **done 2026-12-26** | `playos-tools`, `playos-spec` |
| [Sprint 94](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-94.md) | Dev device atomic deploy/run/log loop (devd `game_tar`/`games_deploy` + CLI `deploy`/`run --profile device`/`logs`, playos-dev `games deploy`) — **done 2026-12-26** | `playos-refdistro`, `playos-tools` |
| [Sprint 95](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-95.md) | Rich `raylib-2d-starter`, updated quickstart + cookbook/API-reference/porting/CI/troubleshooting docs, C++ header check, refreshed samples/skills/agent path — **done 2026-12-28** (`playos-tools` `b6c3951`, `playos-samples` `1a63d43`, `playos-skills` `6393a66`) | `playos-tools`, `playos-samples`, `playos-skills`, `playos-spec`, `playos-refdistro` |
| [Sprint 122](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-122.md) | Game contract test kit/CI automation — **done 2026-12-28** (`playos-tools` `ad83334`, `playos-samples` `a76fc41`, `playos-skills` `9dae75d`, `playos-refdistro` `335fa52`) | `playos-tools`, `playos-samples`, `playos-spec`, `playos-refdistro` |
| [Sprint 123](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-123.md) | Developer workbench/remote iteration loop — **done 2026-12-28** (`playos-tools` `5cbdd03`, `playos-skills` `2e7d379`, `playos-refdistro` `a6bd45d`) | `playos-tools`, `playos-refdistro`, `playos-spec` |
| [Sprint 124](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-124.md) | Gamepad haptics/hotplug/input capabilities — **done 2026-12-31** (`playos-platform-api` `620b44e`, `playos-init` `244a07e`, `playos-samples` `32fc341`, `playos-tools` `7ef179b`, `playos-reference-devices` `c54aa3c`; Ally `haptics=1` + pulse/stop/info/terminate + human-confirmed rumble 2026-12-31) | `playos-platform-api`, `playos-init`, `playos-samples`, `playos-tools`, `playos-refdistro`, `playos-reference-devices` |
| [Sprint 125](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-125.md) | Power/thermal/display-aware game runtime — **done 2026-12-30** (`playos-platform-api` `c47ecc1`, `playos-samples` `8c6fe2b`, `playos-tools` `d6a843f`) | `playos-platform-api`, `playos-tools`, `playos-samples`, `playos-spec` |
| [Sprint 126](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-126.md) | Publisher self-service/release channels — **done 2026-12-30** (`playos-marketplace` `5b7b863`, `playos-cloud` `e4564f0`/`20f0dd5`, `playos-foundation` `b9400ea`, `playos-tools` `57d3a9c`) | `playos-marketplace`, `playos-cloud`, `playos-foundation`, `playos-tools` |
| [Sprint 127](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-127.md) | Cloud saves + PlayOSUniverse SDK expansion — **done 2026-12-31** (`playos-cloud` `ef0b6cf`, `playos-platform-api` `0281208`, `playos-samples` `673a0c8`, `playos-tools` `7e6e825`; local Compose ticket→saves round-trip, Go/Postgres tests, sample builds; live VPS + Ally device run parked) | `playos-platform-api`, `playos-cloud`, `playos-tools`, `playos-samples`, `playos-refdistro` |
| [Sprint 128](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-128.md) | SDK versioning/lockfile/cross-platform hosts — **done 2026-12-28** (`playos-tools` `fef63fe`, `playos-skills` `b2100ee`, `playos-refdistro` `2c772c5`) | `playos-tools`, `playos-refdistro`, `playos-spec`, `playos-skills` |
| [Sprint 129](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-129.md) | Raylib/SDL starter expansion (SDL3 desktop host framework/Meson profile, C++/Raylib, Rust/Zig FFI, 8-template matrix) — **done 2026-12-28** (`playos-tools` `04f3974`, `playos-samples` `b023712`, `playos-refdistro` `53b2218`/`c1b31ed`, `playos-skills` `e049fc9`) | `playos-tools`, `playos-samples`, `playos-refdistro`, `playos-skills`, `playos-spec` |
| [Sprint 130](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-130.md) | Asset/audio/localization pipeline — **done 2027-01-01** (`playos-tools` `1da1fa8`, `playos-samples` `f703fd3`, `playos-skills` `1c07d46`, `playos-refdistro` `8ccf073`; `playos-asset-check-v1`, `docs/assets.md`) | `playos-tools`, `playos-samples`, `playos-spec` |
| [Sprint 137](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-137.md) | Agent-native SDK surface (`context`, `explain`, project `AGENTS.md`, `playos mcp`, `session --screenshot`) — **done 2027-01-01** (`playos-tools` `244c8db`, `playos-skills` `5e36b1b`, spec `00d690b`; SDK tests 194/194, `check-sdk-docs.sh` 694/0; real Weston screenshot + MCP client interop parked) | `playos-tools`, `playos-spec`, `playos-skills` |
| [Sprint 138](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-138.md) | Game recipes + procedural content kit — **done 2027-01-01** (`playos-tools` `7c6746b` + `1e06409`/`ccd423e`/`fb3b303`, `playos-skills` `b8a5140`, `playos-refdistro` `412fbd8`/`6e02570`, spec `de7a454`; ROG Ally controller/lose/win/best-score + SDK bundle verification; `game-recipe-v1`/`recipe.valid`, `raylib-recipe` + 3 packs, `playos asset generate`, 9 templates/131 codes/18 MCP tools; 207 tests, 797 checks, 3-pack headless-Weston screenshots; SDL3 runtime/gamepad/Ally parked) | `playos-tools`, `playos-spec`, `playos-skills`, `playos-refdistro` |
| [Sprint 131](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-131.md) | Crash reporting/diagnostics/support bundles — **specified 2026-12-28; implementation-ready reviewed 2027-01-01 (optional)** (`playos report` 27th CLI + additive `playos crash` + `run --profile device` crash summary, deterministic redacted `.tar.gz` + `playos-crash-report-v1`, MCP 20 tools, S139 report-hint activation; cloud upload parked) | `playos-tools`, `playos-spec`, `playos-skills` |
| [Sprint 139](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-139.md) | Generated-game acceptance kit — **done 2027-01-01** (`playos-tools` `7c38800`, `playos-skills` `5e9cdd3`, spec `6eb5e32`; `playos test --acceptance`, `playos-acceptance-v1`, private headless Weston, fixtures, MCP `sdk_test` options; 221 tests, 841 checks; pixel-baseline/host-profile/device acceptance parked) | `playos-tools`, `playos-spec`, `playos-skills` |

Dependency order: S90 → S91 → S92/S93 (may overlap) → S94 → S95 (done) → S122 (done) →
S123 (done) → S128 (done) → S129 (done) → S125 (done) → S124 (done) → S126 (done) → S127
(done) → S134/S136/S135 (done) → S130 (done 2027-01-01) → S137 (done 2027-01-01) →
S138 (done 2027-01-01) → S139 (done 2027-01-01); optional S131 remains (implementation-ready reviewed 2027-01-01). S127 is
independent of the completed product/hardware lanes where noted in each sprint, with
parallel waves in `roadmap.md`.
