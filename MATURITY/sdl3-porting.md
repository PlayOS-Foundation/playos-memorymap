# sdl3-porting — maturity review (SDL3 framework and porting path)

> **scope** maturity and completeness review of the SDL3 framework, `playos_sdl` bridge, SDK
> porting path and the Taisei worked example · **last-verified** 2027-01-02 ·
> **source of truth** [`MODULES/sdl3-porting.md`](../MODULES/sdl3-porting.md),
> `MODULES/sdk/index.md`, `STATUS.md` parked checks, `playos-tools/` spot-checks ·
> **cost** ~0.8k tokens

**Verdict: narrow, honest lane — mature as a worked example, lightly proven as a generic path.**
S104–S108 shipped the SDL3 framework/bridge and one real port (Taisei v1.4.6), but a single
port backs the checklist and on-device audio/controller/soak checks remain parked.

## Shipped / evidence

- S104–S108 done: SDL3 3.4.20 framework runtime closure + headers/cglm, `playos_sdl` bridge
  (`libplayos_sdl.a` + `playos-sdl.pc`), SDK `sdl3-game` template, `docs/sdl3-porting.md`.
- One committed port: `playos-tools/ports/taisei/` (v1.4.6); bundle fixture verified in CI
  (`sdk-verify.yml`), template validation and build matrix run in CI.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| SDL3-01 | Medium | open, confirmed | Only one real port exists; the generic checklist is not proven on a second project and has no automated conformance test. |
| SDL3-02 | Medium | parked | §Parked 23 (S108): human/audio/controller feel, soak, production-image boot and emulator input for Taisei remain unverified. |
| SDL3-03 | Medium | parked | SDL3 gamepad behavior on hardware is not validated (documented in `MODULES/sdk/index.md` S138 row, parked). |
| SDL3-04 | Low | open | `docs/sdl3-porting.md` largely reflects Taisei specifics; reusable recipe/checklist expansion still pending (`RECIPES/22`, `RECIPES/21` exist as procedures). |

## Completeness

- Framework, bridge, template and one worked port are complete; the porting guide is
  substantiated by one data point only.
- Missing: second worked port, on-device acceptance (audio/controller/soak/production image),
  emulator-input verification.

## Stale claims to refresh in [MODULES/sdl3-porting.md](../MODULES/sdl3-porting.md)

- No major stale claim; page `last-verified` 2026-12-25 predates the still-parked S138 SDL3
  recipe-runtime note — add that status and link the S157/S174 context where relevant.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **sdl3: second port and checklist hardening** — port another C/C++ SDL3 project, turn
  Taisei notes into a reusable checklist/recipe linked from the module page.
- **sdl3: on-device acceptance** — controller/SDL3 gamepad mapping, audio, suspend/resume
  soak and production-image boot for an SDL3 game; close §Parked 23/26 where possible.
- **sdl3: emulator input verification** — verify SDL3 input path in the emulator profile and
  document the limitation or fix.
- **sdl3: playos_sdl parity follow-through** — track the SDK placeholder for bridge rumble,
  controller identity/hotplug and the compositor fullscreen-state placeholder; update
  `docs/sdl3-porting.md` and the parked audio/controller checks.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
