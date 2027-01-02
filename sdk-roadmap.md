# PlayOS SDK — maturity & completeness roadmap

> **scope** phased roadmap for hardening and completing the PlayOS SDK (Platform Core,
> frameworks, templates, `playos` CLI, packaging/store/publish, deploy/session/agent tooling,
> docs) from the 2027-01-02 maturity review · **last-verified** 2027-01-02 ·
> **source of truth** [`MATURITY/sdk.md`](MATURITY/sdk.md) (findings SDK-01…SDK-09),
> [`MODULES/sdk/`](MODULES/sdk/index.md), `playos-tools/`, and the spec lanes
> (Lane M, S174, S175 in `playos-spec/src/sprints/roadmap.md`) · **cost** ~2.4k tokens

**Status: proposed 2027-01-02 — phases and sprint names below are placeholders only.**
No sprint documents are written and no `playos-spec` sprint IDs are allocated; promote a
placeholder to a real sprint (`playos-spec/src/sprints/Sprint-NNN.md`) when scheduled.
The SDK is functionally complete through S139 (grade B); remaining work is build/CI gates,
toolchain/template proof, on-device evidence and capability decisions — see
[`MATURITY/sdk.md`](MATURITY/sdk.md).

## Where the SDK stands (2027-01-02)

- **Shipped:** Platform Core (musl toolchain, `libplayos` 0.13.0 / API v1 minor 13, system
  graphics/audio), raylib 6.0 + SDL3 3.4.20 + cglm + `playos_sdl`, 9 templates, 26-command
  stdlib `playos` CLI, 18-tool SDK MCP server, `.gpk`/store/publish/delta tooling, standalone
  bundle + manager, lockfile/host matrix, session/desktop profiles, recipes/generators,
  asset/locale checks, acceptance tier, 17 docs, skill repo. Host tests 224; doc checker
  842 checks (0 failures).
- **Open:** SDK-01 (no ABI gate in build scripts), SDK-02 (PR CI has no exported-SDK smoke),
  SDK-03 (Rust/Zig FFI parked), SDK-04 (on-device agent/asset/pixel evidence missing),
  SDK-05 (S131 unshipped — pulled forward as prerequisite of S162), SDK-06 (module page/docs
  truth drift), SDK-07 (orphan guards/GAME_ID parse), SDK-08 (sample lifecycle bug cross-ref),
  SDK-09 (session/acceptance 1280×720 expectation vs compositor 1920×1080 nested floor;
  local suite 1 failure/224).

## Phase 1 — Truth, build gates and CI trust

*Do first: cheap, high-leverage gates that stop wrong artifacts and stale truth.*

| Placeholder | Scope | Addresses | Touch |
|---|---|---|---|
| **sdk: ABI gate and build-script correctness** | make `build-device.sh`/`build-emulator.sh` fail on non-musl ELF interpreter and missing `bin/game`; parse `GAME_ID` in Python (not `sed`); fixture tests | SDK-01, TOOLS-01/04/06 | `playos-tools` |
| **sdk: exported-SDK PR CI smoke** | cached exported SDK in a scheduled/PR workflow running `smoke.sh`, `validate-templates.sh` and a template build; wire `sync-playos-protocol.sh --check` + `check-large-deletions.sh` and `check-sdk-docs.sh` into required CI | SDK-02, SDK-07 | `playos-tools`, `playos-refdistro` |
| **sdk: session/acceptance size alignment** | reconcile compositor nested-output 1920×1080 floor (`cee1811`) with `playos session --size` and the S139 acceptance 1280×720 expectation; run real-session tests in CI | SDK-09 | `playos-tools`, `playos-compositor` |
| **sdk: truth refresh** | sync `MODULES/sdk` pages (pin `912cbe2`, libplayos 0.13/minor 13, 9 templates, 26 commands, 18 MCP tools, 224 tests, 842 checks), `docs/sdk.md` verification date, `playos-tools/AGENTS.md` counts, doc-checker wording | SDK-06 | `playos-memorymap`, `playos-tools` |
| **sdk: S131 delivery and decision** | implement S131 crash diagnostics/support bundles (spec implementation-ready, local-only) — pulled forward because **S162** depends on it; activate the S139 `playos report` hint; if not prioritized, formally park and unblock S162 via the documented fallback | SDK-05, S162 prerequisite | `playos-spec`, `playos-tools`, `playos-platform-api` |

## Phase 2 — Template, toolchain and documentation proof

*Prove the whole matrix works, not only the stdlib CLI.*

| Placeholder | Scope | Addresses | Touch |
|---|---|---|---|
| **sdk: FFI and template closure** | compile/link `rust-game` + `zig-game` in a prepared CI image; prove the 9-template build matrix (device/desktop/emulator/session where supported) with recorded artifacts; make `check-ffi-starters.sh` fail (not park) when toolchains are available | SDK-03 | `playos-tools`, CI |
| **sdk: template quality sweep** | shared background/suspend lifecycle idiom in templates/samples, `-Wall -Wextra` on template CMakeLists, headless lifecycle smoke per template; refresh template READMEs | SDK-08, SAMP-01/02 | `playos-tools`, `playos-samples` |
| **sdk: documentation accuracy pass** | re-verify `docs/sdk.md`/quickstart/cookbook/API-reference examples against current `libplayos` 0.13; add CI-checked snippet/command examples, bump verification dates, update `docs/sdk.md` compatibility table | SDK-06 | `playos-tools` |
| **sdk: playos_sdl parity (rumble, controller identity/hotplug)** | implement `SDL_VirtualJoystickDesc.Rumble`/`RumbleTriggers` → `playos_input_set_rumble`/`stop_rumble` (gated by `playos_input_haptics_supported`, stop on background/shutdown); set `name`/`vendor_id`/`product_id` from `PlayOSControllerInfo` and detach/re-attach on `playos_input_controller_generation()` change; expose `playos_sdl_controller_info()`; tests + docs (`docs/sdl3-porting.md`). Fullscreen flag is fixed by the compositor placeholder (`compositor: advertise xdg fullscreen state for game surfaces`) | SDK-10, bridge limits | `playos-tools`, coordinate `playos-compositor` |
| **sdk: framework policy and decision guide** | publish the bundled-framework policy (below) and a decision matrix in `docs/graphics.md`/`docs/sdk.md`: raylib (first-party/templates) vs SDL3 + `playos_sdl` (upstream ports) vs raw GL/Vulkan; optional/layered rules, pinned-version track, notices and image/SDK sync | framework policy | `playos-tools`, `playos-memorymap` |

## Phase 3 — Device, agent and acceptance evidence

*Turn host/headless results into recorded device evidence.*

| Placeholder | Scope | Addresses | Touch |
|---|---|---|---|
| **sdk: on-device acceptance pass** | record on the Ally: `playos context`/`explain`/`mcp`, `session --screenshot`, asset/locale validation, S139 acceptance, pixel-baseline comparison and `host_profile`; close or re-park §Parked 30/32/26 | SDK-04 | `playos-tools`, `playos-memorymap` |
| **sdk: acceptance tier and session hardening** | make the S139 acceptance tier deterministic (size/timeout/PNG validation) across headless and real session; cover weston/session payload in CI; document limitations | SDK-09, SDK-04 | `playos-tools`, `playos-compositor` |
| **sdk: deploy and workbench closure** | close S94/S123 device deploy/run/log/profile/bench/crash checks on a rebuilt dev image (S129/S140 image rebuild), emulator payload verification, MCP parity evidence | SDK-04, §Parked 22g/26 | `playos-tools`, `playos-refdistro` |

## Phase 4 — Capability decisions and ecosystem follow-through

*Coordinate with the lanes that own future capability; schedule only when prioritized.*

| Placeholder | Scope | Addresses | Touch |
|---|---|---|---|
| **sdk: publisher metadata CLI parity** | expose the S175 app-level display metadata (`publisher`, `categories`, `tags`, `age_rating`, `requirements`) in `playos` CLI/publish flows and docs so CLI-first publishers match the web console; coordinated with **S175 (Lane Z)** | SDK completeness | `playos-tools`, `playos-marketplace` |
| **sdk: glibc guest profile (tracked, owned by S174)** | SDK `device-glibc` profile + `PT_INTERP` libc validation are part of **S174 (Lane X)** — do not duplicate; record SDK-side evidence when S174 lands | S174 coordination | `playos-tools` |
| **sdk: native host watch item** | revisit Windows/macOS SDK hosts only on an ADR-0026 trigger; no scheduled work | parked watch | — |

## Bundled framework policy (2027-01-02)

- **Keep Raylib 6.0 and SDL3 3.4.20 bundled** as pinned, optional frameworks: raylib is the
  PlayOS-native 2D/3D layer for templates/samples/first-party apps; SDL3 + `playos_sdl` is the
  path for porting existing Linux SDL games. Both are exported for device (musl) and desktop
  (glibc host) targets; projects that use neither never see them.
- **No new bundled engines** (Godot/Qt/SDL2/…); existing glibc games/apps belong to the
  **S174** guest-runtime path, not new SDK frameworks. Revisit only via an ADR.
- **Parity over replacement:** close SDL bridge gaps (rumble, controller identity/hotplug,
  fullscreen state via the compositor) instead of forking SDL or dropping the bridge; keep
  `playos_sdl` a thin static glue lib with no `PLAYOS_API_VERSION` change.
- **Version pinning and sync:** frameworks stay pinned in the SDK image/export and recorded in
  `sdk-manifest.json`/`playos.lock.json`; notices/licenses updated with S154 checks; exported-SDK
  CI builds both framework families (see Phase 2).

## Ordering and gates

1. **Phase 1 → Phase 2 → Phase 3 → Phase 4.** Phase 1 is unblocked immediately and small;
   Phase 2 needs a prepared exported-SDK/CI image (no operator/legal gate); Phase 3 needs an
   Ally on a rebuilt dev image (hardware evidence gate); Phase 4 items are decisions or
   coordination with **S174** / **S175** — schedule after those specs land.
2. **No SDK sprint doc is written yet.** The placeholders above map 1:1 to the placeholder
   rows in [`playos-roadmap.md`](playos-roadmap.md) §Module maturity polish; when a
   placeholder is promoted, create the sprint in `playos-spec`, register it in SUMMARY and
   `roadmap.md`, and replace the placeholder row.
3. **No catalog/OS/ABI change implied:** ABI remains `PLAYOS_API_VERSION 1` (additive minor
   bumps only); `catalog-v1` untouched; `libplayos` symbols never renamed/removed.
