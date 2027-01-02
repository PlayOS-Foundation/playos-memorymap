# PlayOS SDK — target design

> **scope** target design and invariants for the SDK surface · **last-verified** 2026-12-28 · **source of truth** `playos-spec/src/sprints/Sprint-90.md`–`Sprint-95.md`, `Sprint-122.md`–`Sprint-132.md`, `sdk-lockfile.md`, `sdk-desktop-shim.md`, ADR-0026, and `playos-tools/docs/sdk.md` · **cost** ~0.6k tokens

> Back to [SDK overview](index.md).

## Target design
```text
sdk/bin/playos (stdlib Python) + sdk/py/playos_cli
  templates/ new/ validate/ check/ asset check/ context/ explain/ mcp/ build/ run/ session/ dev/ test --report/ ci init/ profile/ bench/ crash/ doctor/ lock update/ sdk info|fetch-emulator|install|use|update|list
        │
        ├─ templates/ (canonical: gl-wsi, raylib-game, raylib-2d-starter, cpp-game, sdl3-game, vulkan-wsi, rust-game, zig-game)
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
- **Workbench:** `playos dev` watch/rebuild/relaunch, `profile`/`bench`/`crash` wrappers,
  verified emulator fetch/cache and MCP `dev_select`/parity share the same devd ops.
- **Content/agent maturity:** guided quickstart, cookbook/API/porting/CI docs, rich starter,
  C++ compatibility check, current skills + MCP/JSON coverage and an agent-path smoke test.