# tools — maturity review (SDK, `playos` CLI, packaging/tooling)

> **scope** maturity and completeness review of `playos-tools` (SDK scaffolding, unified
> `playos` CLI, templates, packaging/store tooling, dev tooling) · **last-verified** 2027-01-02 ·
> **source of truth** [`MODULES/tools/`](../MODULES/tools/index.md) pages,
> [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-tools/` · **cost** ~1.0k tokens

**Verdict: broad coverage (grade B), page refreshed 2027-01-02.** S93/S95/S130/S137–S139/S154
landed a large tooling surface (CLI, packaging, templates, docs, CI); the module page and issues
register are now synced to `playos-tools` `912cbe2`. The main functional gap is that the SDK build
scripts still do not enforce the musl ABI.

## Shipped / evidence

- `sdk/scripts/` — 11 build/check scripts incl. `build-session.sh`, `validate-manifest.py`,
  `check-ffi-starters.sh`, `smoke.sh`, `validate-templates.sh`.
- `sdk/py/playos_cli/` — ~40 modules covering `store`, `package`, `asset`, `assetgen`, `recipe`,
  `context`, `mcp`, `acceptance`, `workbench`, `ci_init`, `session`, `dev`, `templates`, …
- 9 templates (incl. `cpp-game`, `rust-game`, `zig-game`, `sdl3-game`, `raylib-recipe`);
  17 docs (`agent-api.md`, `assets.md`, `recipes.md`, `sdl3-porting.md`, `session.md`,
  `benchmarking.md`, `ci.md`, packaging/store docs).
- CI `sdk-verify.yml` + `license.yml`: CLI unit tests, `playos-dev` tests, package/store
  round-trip, bundle-manifest fixture, FFI starter checks, doc checks, template validation.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| TOOLS-01 | High | open, confirmed | `sdk/scripts/build-device.sh:55-66` and `build-emulator.sh:90-98` only print `file "$BIN"` + hint; neither checks `ld-musl-x86_64.so.1` nor exits non-zero — a glibc-linked binary ships silently. |
| TOOLS-04 | Medium | open, confirmed | `build-emulator.sh:111` extracts `"id"` with `sed` + `head -1`; unquoted/malformed ids flow unvalidated into `--game-id`. |
| TOOLS-06 | Medium | open, confirmed | Missing `bin/game` only warns and returns success in `build-device.sh:64-65` (emulator hard-fails at `:92-94`). |
| TOOLS-03 | Medium | half open | CI exists, but the orphan guards `tools/sync-playos-protocol.sh --check` and `tools/check-large-deletions.sh` are still not wired into any workflow. |
| TOOLS-07 | Low | open, not re-verified | Dead `|| echo 0` fallback noted in the register. |

## Completeness

- Tooling covers build/cli/package/store/session/agent/recipes; packaging/`.gpk`/`publish` and
  templates now exist (old TOOLS-08 is stale).
- Missing: musl ABI enforcement in the build path (the highest-value gap); `playos-dev`
  smoke/bench/crash validity remains parked on the device (§Parked 22g/26).
- SDK export/desktop profile wiring is documented and exercised in CI (`sdk-verify.yml`).

## Page refresh (2027-01-02)

- [MODULES/tools/](../MODULES/tools/index.md) + [issues.md](../MODULES/tools/issues.md) refreshed: libplayos 0.13.0, CLI/templates/docs/CI facts added, TOOLS-01/03/04/06 line numbers updated, TOOLS-08 marked obsolete/fixed, `last-verified` 2027-01-02.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **sdk: ABI gate** — make `build-device.sh`/`build-emulator.sh` reject non-musl ELF
  interpreters with a clear error; test with a glibc fixture.
- **tools: CI guards and id parsing** — wire `sync-playos-protocol.sh --check` and
  `check-large-deletions.sh` into `sdk-verify.yml`, parse `GAME_ID` with Python, fail on
  missing `bin/game`.
- **tools: module page refresh** — re-date to 2027-01, sync ABI/commands/templates/CI facts and
  close TOOLS-08/TOOLS-03 entries.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
