# sdk — maturity review (cross-cutting developer and AI-agent experience)

> **scope** maturity and completeness review of the cross-cutting SDK surface (`playos-tools/sdk`
> + docs/templates/skills + packaging/deploy tooling) · **last-verified** 2027-01-02 ·
> **source of truth** [`MODULES/sdk/`](../MODULES/sdk/index.md) pages
> ([current state](../MODULES/sdk/current-state.md), [target design](../MODULES/sdk/target-design.md)),
> `STATUS.md` parked checks, `playos-tools/` spot-checks · **cost** ~0.9k tokens

**Verdict: most complete cross-cutting lane (Lane M through S139 shipped).** Build truth, CLI,
standalone bundle/versioning, `.gpk` packaging/store, deploy loop, recipes/assets/agent surface
all exist with strong host/CI evidence. Remaining gaps are drift, a few unverified device/FFI
paths, and the optional unshipped S131.

## Shipped / evidence

- Sprints S90–S95, S122–S130, S132, S134–S139 done; SDK tests 24→221, doc checks 294→841.
- 26 `playos` CLI commands and 18 MCP tools documented; templates (9), docs (17), agent surface
  (`playos context`/`explain`/`mcp`), recipes/procedural content, asset/audio/shader/locale
  validation, session/desktop profile, lockfile + SDK manager, device deploy loop.
- Target design (platform core + frameworks + agent-friendly truth) realized in the tree.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| SDK-01 | Low | open, confirmed | Page drift: `MODULES/sdk/index.md` cites pin `c49527e`, while the workspace pin/HEAD moved to `912cbe2`; template count says "eight" at `index.md:17` but nine exist (`raylib-recipe`). |
| SDK-02 | Medium | open | Rust/Zig FFI starters never compiled end-to-end (`cargo`/`zig` absent; explicit PARKED); no full-image rebuild for S129 (§Parked 26). |
| SDK-03 | Medium | parked | S130 asset/audio/shader/locale acceptance mostly host-side; on-device pixel-baseline comparison and `host_profile` profiling still open (§Parked 32). |
| SDK-04 | Low | parked | External model-in-the-loop evaluation of the agent surface not run (§Parked 30); `playos context/explain/mcp` and `session --screenshot` lack a recorded on-device pass. |
| SDK-05 | Medium | unshipped | S131 crash diagnostics/support bundles is optional implementation-ready but not shipped — the one named SDK-lane capability still absent. |

## Completeness

- The developer platform is functionally complete for authoring/building/packaging/publishing;
  on-device acceptance of the agent path and FFI starters are unverified rather than missing.
- S131 remains optional/unshipped; no catalog/cloud upload of crash bundles by design (parked).

## Stale claims to refresh in [MODULES/sdk/](../MODULES/sdk/index.md)

- Pin `c49527e` → current `912cbe2` (S154/P4 era); template count 8→9; minor-version mentions
  mixed between 0.9.0 and 0.12/0.13 in `current-state.md`; page `last-verified` 2026-12-28.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **sdk: truth refresh and FFI closure** — refresh pin/version/template counts, compile and
  test the Rust/Zig FFI starters in a prepared CI image, re-baseline on-device agent surface.
- **sdk: S131 decision** — promote crash diagnostics/support bundles to a scheduled sprint or
  formally park it with the memory-map entry updated.
- **sdk: on-device acceptance pass** — record `playos context/explain/mcp`, `session
  --screenshot`, asset/locale checks and pixel-baseline comparison on the Ally.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
