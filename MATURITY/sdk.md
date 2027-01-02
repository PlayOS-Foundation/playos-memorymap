# sdk — maturity review (cross-cutting developer and AI-agent experience)

> **scope** maturity and completeness review of the PlayOS SDK surface — Platform Core,
> optional frameworks, 9 starter templates, unified `playos` CLI, packaging/store/publish,
> standalone bundle, deploy/session/agent tooling, docs and skills · **last-verified** 2027-01-02 ·
> **source of truth** [`MODULES/sdk/`](../MODULES/sdk/index.md) pages
> ([current state](../MODULES/sdk/current-state.md), [target design](../MODULES/sdk/target-design.md)),
> `playos-tools/` (HEAD `912cbe2`: `AGENTS.md`, `docs/`, `sdk/`, `templates/`, `tools/`),
> `tools/check-sdk-docs.sh` (run 2027-01-02: **842 checks, 0 failures**), `STATUS.md` parked
> checks · **cost** ~2.6k tokens

**Verdict: complete developer platform, strong tooling truth, maturity gaps are in build
gates and unverified device/toolchain paths (grade B, complete-through-S139).** The layered
SDK (Platform Core + raylib 6.0/SDL3 3.4.20 + cglm + `playos_sdl`), 9 templates, 26-command
stdlib `playos` CLI, 18-tool SDK MCP server, `.gpk`/store/publish/delta tooling, standalone
bundle + manager, session/desktop profiles, recipes/assets/acceptance and the agent surface
all exist and pass their host/doc checkers. The main gaps: the SDK build scripts still do not
fail on a non-musl binary, the PR CI never builds against an exported SDK, FFI starters are
unverified; the module page was refreshed 2027-01-02 (minor drift remains in repo docs).

## Shipped / evidence (verified 2027-01-02)

- **Sprints:** S90–S95, S122–S130, S132, S134–S139 done; only optional **S131** (crash
  diagnostics/support bundles) remains specified/unshipped. Lane M is functionally complete.
- **Surface measured in the tree today:** `playos-tools` HEAD **`912cbe2`** (pin
  `versions.lock` matches); **9** templates (`gl-wsi`, `vulkan-wsi`, `raylib-game`,
  `raylib-2d-starter`, `raylib-recipe`, `cpp-game`, `sdl3-game`, `rust-game`, `zig-game`);
  **17** markdown docs in `docs/` (16 guides + notices); **26** `playos` commands;
  **18** SDK MCP tools (`sdk_context`, `sdk_explain`, …, `sdk_pkg_verify`); **11** scripts in
  `sdk/scripts/`; **35** CLI modules (stdlib only) and **18** test modules in `sdk/tests/`.
- **Checks run for this review (2027-01-02):** `tools/check-sdk-docs.sh` → **842 checks, 0 failures**
  (required files, stale-path scan, markdown links, documented paths, API-reference symbols
  13 headers / 93 symbols, skill/sample sibling checks, shell/Python syntax, manifests);
  `sdk/bin/playos --version` → `playos 0.2.0`; `templates list` → 9; `--help` → 26 commands;
  `python3 -m unittest discover -s sdk/tests` → **224 tests ran, 1 failure**
  (`test_playos_s139.test_real_acceptance_good_fixture`: screenshot width 1920 vs expected
  1280 — real-session test enabled only when weston + exported session payload are present;
  see SDK-09).
- **Release path:** `playos-refdistro/scripts/export-sdk.sh` / `export-sdk-bundle.sh` /
  `export-sdk-headers.sh` / `sdk-bundle-smoke.sh`; dev-release and release workflows build
  and smoke the standalone SDK bundle; desktop/emulator/session exported payloads present.
- **Platform ABI shipped to SDK:** `libplayos` 0.13.0, `PLAYOS_API_VERSION 1` minor 13;
  cloud services/saves, store, account, removable storage, haptics, quality recommendation
  all documented (`docs/sdk.md`, `docs/cloud-services.md`, `docs/api-reference.md`).
- **Agent surface:** `playos context` (bounded context pack), `explain` (126-entry code
  catalogue), `mcp` (stdio, 18 tools), per-project `AGENTS.md`, `session --screenshot`;
  consolidated skill in `playos-skills` (`check-repo.sh` clean per repo docs).

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| SDK-01 | High | open, confirmed | **No ABI gate in the SDK build scripts.** `sdk/scripts/build-device.sh` prints `file "$BIN"` and a hint, never checks `ld-musl-x86_64.so.1` and never fails; a glibc-linked binary ships silently. Same in `build-emulator.sh`. Missing `bin/game` only warns in `build-device.sh` (emulator hard-fails). This is the highest-value developer-experience trap (TOOLS-01/06). |
| SDK-02 | Medium | open, confirmed | **PR CI never builds against an exported SDK.** `sdk-verify.yml` runs stdlib CLI/`playos-dev` tests, no-SDK CLI smoke, package/store round-trip, bundle-manifest fixture, FFI park check, doc check and manifest validation only; `smoke.sh`, `validate-templates.sh`, template build matrix and `sdk-bundle-smoke.sh` run in release/dev-release workflows or manually. A change that breaks exported-SDK builds can merge green. |
| SDK-03 | Medium | open, confirmed | **FFI starters unverified.** `check-ffi-starters.sh` prints `PARKED rust-game` / `PARKED zig-game` and exits 0 when toolchains/exported headers are absent (the CI case): `rust-game`/`zig-game` compile/link has never been exercised end-to-end (§Parked 26). |
| SDK-04 | Medium | open | **Agent/acceptance device evidence missing.** `playos context`/`explain`/`mcp`, `session --screenshot`, S130 asset/audio/shader/locale and S139 acceptance are host/headless-validated; on-device pixel-baseline comparison, `host_profile` profiling (#32) and external model-in-the-loop MCP evaluation (#30) remain parked; no recorded Ally pass for the agent surface. |
| SDK-05 | Medium | unshipped (pulled forward) | **S131 crash diagnostics/support bundles** is optional in title but not shipped; the reorganized spec roadmap pulls it forward as the prerequisite of S162. Docs correctly say unavailable. |
| SDK-06 | Low | partly fixed | **Doc/module-page drift.** `MODULES/sdk/index.md` + `current-state.md` refreshed 2027-01-02 (pin `912cbe2`, 9 templates, `libplayos` 0.13.0/minor 13, 26 commands, 18 MCP tools, 224 tests, 842 checks; dated sprint sections labelled history). Remaining outside this map: `docs/sdk.md` verification date, `tools/check-sdk-docs.sh` "all eight" wording, `playos-tools/AGENTS.md` 17 vs 18 `sdk_*` MCP tools. |
| SDK-07 | Low | open, confirmed | **Orphan guards not wired:** `tools/sync-playos-protocol.sh --check` and `tools/check-large-deletions.sh` are not referenced in any workflow (TOOLS-03); `GAME_ID` is parsed from `manifest.json` with bare `sed` in `build-emulator.sh` (TOOLS-04). |
| SDK-08 | Low | cross-ref | The canonical quickstart sample `sdk-reference` has the backgrounding `EndDrawing` bug (`SAMP-01` in [samples](samples.md)) — first-contact SDK experience inherits it. |
| SDK-09 | Medium | open, confirmed | **Session/acceptance size contract drift.** `playos-compositor` `cee1811` (S148) floors the nested Wayland output at 1920×1080 (`compositor.c:38-64`), so `playos session --size 1280x720` and the S139 acceptance expectation (`test_playos_s139.py:408`, W×H 1280×720) no longer match: the local host suite fails with screenshot width 1920. Align the `session`/acceptance size contract (or expectation) with the compositor floor. |
| SDK-10 | Medium | open, confirmed | **`playos_sdl` parity limits.** SDL3's `SDL_VirtualJoystickDesc` supports `Rumble`/`RumbleTriggers` (`SDL_joystick.h:490-491`) but the bridge leaves them unset (SDL rumble is a no-op), attaches with `vendor_id/product_id = 0` and fixed name, never re-attaches on `playos_input_controller_generation()` hotplug, and has no controller-info helper; fullscreen flag depends on the compositor advertising xdg fullscreen state (`compositor` COMP-08). |

## Completeness

- **Complete:** layered toolchain/frameworks, CLI lifecycle (new/validate/check/build/run/
  test/session/dev/deploy/logs/profile/bench/crash/doctor/ci/lock/sdk/pkg/store/auth/publish/
  asset/context/explain/mcp), packaging/signing/delta/publish, standalone bundle smoke and
  manager, lockfile/host matrix, recipes/generators, docs set, skill repo.
- **Not yet present / unverified:** crash diagnostics (S131), glibc guest-runtime SDK
  `device-glibc` profile (future **S174**, not a v1 promise), native Windows/macOS SDK hosts
  (deferred ADR-0026), verified Rust/Zig FFI builds, exported-SDK builds in PR CI, recorded
  on-device agent/asset/pixel acceptance, and a green real-session acceptance suite on this
  host (SDK-09).
- No missing core capability vs the SDK target design; gaps are gates, evidence and doc truth.

## Page refresh (2027-01-02)

- [MODULES/sdk/](../MODULES/sdk/index.md) + [current-state.md](../MODULES/sdk/current-state.md) refreshed: pin `912cbe2`, 9 templates, libplayos 0.13.0/minor 13, 26 commands, 18 MCP tools, 224 tests, 842 doc checks, `last-verified` 2027-01-02; dated sprint sections marked history. Remaining outside this map: `playos-tools` docs date/AGENTS counts.

## Proposed polish sprints (placeholders — no sprint doc yet)

Full phased roadmap with ordering, gates and findings mapping: [`sdk-roadmap.md`](../sdk-roadmap.md).

- **sdk: ABI gate and build-script correctness** — fail `build-device.sh`/`build-emulator.sh`
  on non-musl ELF interpreter and missing `bin/game`, parse `GAME_ID` safely in Python, fixture tests.
- **sdk: exported-SDK PR CI smoke** — scheduled/PR job with a cached exported SDK running
  `smoke.sh`/`validate-templates.sh`/template build matrix; wire the orphan guards and
  `check-sdk-docs.sh` into the required CI set.
- **sdk: FFI and template closure** — compile/link `rust-game` + `zig-game` in a prepared CI
  image, prove the 9-template build matrix and keep parked status explicit.
- **sdk: truth refresh** — sync `MODULES/sdk` pages (pin, version, template/command/MCP/doc
  counts), docs verification dates and AGENTS counts; close SDK-06/SDK-07.
- **sdk: playos_sdl parity (rumble, controller identity/hotplug)** — wire SDL virtual-joystick
  `Rumble`/`RumbleTriggers` to `playos_input_*`, populate identity from `PlayOSControllerInfo`
  and re-attach on generation change; add controller-info helper + tests/docs (SDK-10).
- **sdk: session/acceptance size alignment** — reconcile the compositor nested-output
  1920×1080 floor with `playos session --size` and the S139 acceptance expectation (SDK-09),
  re-run the real-session tests in CI.
- **sdk: on-device acceptance pass** — record `context`/`explain`/`mcp`, `session --screenshot`,
  asset/locale checks and pixel-baseline comparison on the Ally; decide/promote S131.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
