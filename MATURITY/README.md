# Maturity — reviews and polish roadmaps

> **scope** index of per-module and OS-level maturity reviews and their polish roadmaps ·
> **last-verified** 2027-01-02 · **source of truth** the linked review pages plus
> `playos-spec/src/sprints/roadmap.md` (Lanes V/W and the current queue) ·
> **cost** ~1.2k tokens

A maturity review looks at one module (or the OS as a whole), records evidence from the tree
and from parked checks, prioritizes the gaps, and proposes the polish/maturity sprints that
close them. It complements [`CODE-REVIEW.md`](../CODE-REVIEW.md) (is the code healthy?) with
"what should we harden or polish next?".

## Reviews written

| Area | Review | Roadmap / sprint write-ups | Status |
|---|---|---|---|
| **PlayOS OS** (boot/update, installer, QA, diagnostics, security, storage, device polish, UX) | [`playos-maturity.md`](../playos-maturity.md) | [`playos-roadmap.md`](../playos-roadmap.md) — S159–S170 | review written 2027-01-02; sprints specified |
| **shell** (`playos-shell` console UI) | [`MODULES/shell/maturity.md`](../MODULES/shell/maturity.md) | Phase 1/2/3 write-ups: [`maturity-phase1.md`](../MODULES/shell/maturity-phase1.md), [`maturity-phase2.md`](../MODULES/shell/maturity-phase2.md), [`maturity-phase3.md`](../MODULES/shell/maturity-phase3.md) | review written 2027-01-01; Phase 1–2 done, Phase 3 in progress |
| **PlayOS SDK** (cross-cutting developer experience) | [`MATURITY/sdk.md`](sdk.md) | [`sdk-roadmap.md`](../sdk-roadmap.md) — 4 phases + sprint placeholders | review written 2027-01-02; complete through S139 |

## Per-module pages

Every module now has a lightweight maturity review written 2027-01-02 (verdict, evidence,
findings table, completeness, page-refresh note and proposed polish-sprint placeholders);
the shell has the full phased review + sprint write-ups. Proposed sprint placeholders are
listed per module and consolidated in [`playos-roadmap.md`](../playos-roadmap.md) — they are
names/scopes only, no sprint documents are written yet.

| Module | Maturity review | Verdict | Module pages |
|---|---|---|---|
| init — PID 1 | [`init.md`](init.md) | B− mature-with-debt; INIT-01 High | [`MODULES/init/`](../MODULES/init/index.md) |
| compositor — Wayland session | [`compositor.md`](compositor.md) | B− complete; trust gap + tests | [`MODULES/compositor/`](../MODULES/compositor/index.md) |
| shell — console UI | [`MODULES/shell/maturity.md`](../MODULES/shell/maturity.md) | full review + phases | [`MODULES/shell/`](../MODULES/shell/index.md) |
| platform-api — libplayos | [`platform-api.md`](platform-api.md) | C+ largest surface; ABI/durability | [`MODULES/platform-api/`](../MODULES/platform-api/index.md) |
| runtime — protocol + trusted client | [`runtime.md`](runtime.md) | C correct-on-wire; leak + error leak | [`MODULES/runtime/`](../MODULES/runtime/index.md) |
| refdistro — image and services | [`refdistro.md`](refdistro.md) | B mature; RD-01 Critical installer bug | [`MODULES/refdistro/`](../MODULES/refdistro/index.md) |
| samples — reference games | [`samples.md`](samples.md) | B− 21 samples; lifecycle/warnings open | [`MODULES/samples/`](../MODULES/samples/index.md) |
| tools — SDK and tooling | [`tools.md`](tools.md) | B coverage broad; page refreshed; musl ABI gate + CI guards missing | [`MODULES/tools/`](../MODULES/tools/index.md) |
| sdk — cross-cutting developer experience | [`sdk.md`](sdk.md) · roadmap [`sdk-roadmap.md`](../sdk-roadmap.md) | B complete through S139; ABI gate, exported-SDK CI, FFI unverified, S131 unshipped, SDK-09 size-contract test failure | [`MODULES/sdk/index.md`](../MODULES/sdk/index.md) |
| device-profiles — cross-cutting | [`device-profiles.md`](device-profiles.md) | implemented; 1/3 profiles HW-validated | [`MODULES/device-profiles.md`](../MODULES/device-profiles.md) |
| sdl3-porting — cross-cutting | [`sdl3-porting.md`](sdl3-porting.md) | worked example; one port, device checks parked | [`MODULES/sdl3-porting.md`](../MODULES/sdl3-porting.md) |

## Adding a module review

1. Study [`playos-maturity.md`](../playos-maturity.md), the module reviews in this folder
   and [`MODULES/shell/maturity.md`](../MODULES/shell/maturity.md) for the shape: verdict,
   evidence from the tree and parked checks, prioritized findings, proposed sprints.
2. Start from the module's [`issues.md`](../MODULES/README.md), quality grade in
   [`CODE-REVIEW.md`](../CODE-REVIEW.md), and its §Parked checks in [`STATUS.md`](../STATUS.md).
3. Write the review, replace the placeholder page here (keep the freshness header), and add
   the sprint docs in `playos-spec/src/sprints/` + roadmap.
