# playos-tools — issue register

> **scope** actionable defects in this module, traceable to the review or to code · **last-verified** 2026-12-24 (TOOLS-03 re-checked: guards still not wired into CI; rows predate S57–S59 additions) · **source of truth** `CODE-REVIEW.md` + `playos-tools/` · **cost** ~1k tokens

## Severity rubric

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

## Issues

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| TOOLS-01 | High | Device ABI check reports, never fails | `sdk/scripts/build-device.sh:29-33`; `sdk/scripts/build-emulator.sh:57-59` | a sample whose CMake ignores the toolchain file ships a glibc binary that only fails on-device | open |
| TOOLS-02 | Medium | `PLAYOS_SDK` means different things in 4 places | `sdk/scripts/build-emulator.sh:15` vs `:31`/`:39`; `build-desktop.sh:8`; `docs/sdk.md:45` | wrong root → misleading "Run export-sdk.sh" error | open |
| TOOLS-03 | Medium | The two guards are dead code — nothing runs them | no `.github/workflows/`; `sync-playos-protocol.sh --check` and `check-large-deletions.sh` invoked nowhere | mirror drift and the `G-034` truncation class go undetected | open |
| TOOLS-04 | Medium | `GAME_ID` parsed with bare `sed`, unvalidated | `sdk/scripts/build-emulator.sh:72` | nested/reordered `"id"` boots the wrong game-id or nothing | open |
| TOOLS-05 | Medium | pkg-config example builds a glibc/musl mixed binary | `docs/sdk.md:88-91` + `sdk/pkgconfig/playos.pc:10` | developer following the example links host gcc against device `libplayos.so` | open |
| TOOLS-06 | Medium | Missing `bin/game` warns and exits 0 | `sdk/scripts/build-desktop.sh:38-46`; `build-device.sh:32-34` | a broken sample "succeeds" and only fails when run | open |
| TOOLS-07 | Low | Dead `\|\| echo 0` fallback masks a typo'd range | `tools/check-large-deletions.sh:47,49` | intended fallback never runs; hides a bad base ref | open |
| TOOLS-08 | Low | Repo identity docs describe packaging/`.gpk`/templates that don't exist | `AGENTS.md:5-7,12-21`; `README.md`; `.github/copilot-instructions.md:3-6` | a new maintainer looks for a packaging CLI that was never written | open |

## Dependency between issues

- **TOOLS-02 first** — unify the `PLAYOS_SDK`/`PLAYOS_REFDISTRO` contract; every other script fix depends on being able to run the scripts with a correct root.
- **TOOLS-01 and TOOLS-06 together** — same report-vs-fail pattern; extract one helper and make both hard-fail. TOOLS-05's mixed binary is then caught by the same check.
- **TOOLS-04 and TOOLS-05 independent** — no ordering.
- **TOOLS-03 last** — wire the guards into CI after TOOLS-01 exists, so the workflow has a real check to fail on.
- **TOOLS-07 and TOOLS-08** — independent cleanup, any time.

## Closing an issue

1. Change the code in `playos-tools/` (or the docs for TOOLS-05/08).
2. Add or adjust the guard/CI check that proves the fix — this repo has no `ctest`.
3. Flip `Status` to `fixed` and bump `last-verified` in the header.
