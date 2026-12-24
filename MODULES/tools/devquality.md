# playos-tools — quality assessment

> **scope** grades, strengths, weaknesses, patterns and the most misleading claim for this module only · **last-verified** 2026-12-24 · **source of truth** `CODE-REVIEW.md` + `playos-tools/` (review 2026-11-12; S57–S59 additions re-read 2026-12-24) · **cost** ~1k tokens

Grades from the 2026-11-12 review of the then-15 tracked shell/CMake files. The repo has since
grown to 56 tracked files: generated-SDK export layout, `sdk/cmake/PlayOSShaders.cmake`,
`sdk/perf/playos_perf.h` + `sdk/perf/test_playos_perf.c`, `sdk/scripts/validate-templates.sh` /
`smoke.sh`, `templates/{gl-wsi,vulkan-wsi,raylib-game}` and `docs/graphics.md` (S57–S59). Those
additions include host-testable pieces (the perf header test, template validation) that the
original grades do not reflect.

## Grades

| Dimension | Grade | Justification |
|---|---|---|
| Structure & layering | B | clean `sdk/{cmake,pkgconfig,scripts}` + `tools/` split; generated payloads gitignored; no build/CI glue; `sdk/` mixes committed scaffolding with gitignored output |
| Readability | A | `set -eu`, `${VAR:?msg}`, single-purpose scripts, genuinely explanatory header comments |
| Error handling & robustness | B | `set -eu` + existence checks + `mktemp`/`trap` everywhere; but ABI "reported, not enforced", missing-binary exits 0 |
| Resource management | A | small surface, correct `mktemp`+`trap` cleanup, no leaks or fd misuse |
| Consistency | C | `06-conventions.md` C rules are N/A (no C); `PLAYOS_SDK` semantics, warning flags, and the AGENTS golden rules vs reality all diverge |
| Testability & tests | D | zero tests, zero CI; scripts runnable only with a full SDK/refdistro; the two guards are never invoked |
| Documentation | B | `docs/sdk.md` accurate; README is a one-liner; AGENTS/copilot describe tools that don't exist |
| **Overall** | **B** | readable, disciplined shell undermined by an unenforced ABI and dead guards |

## Strengths

- `tools/check-large-deletions.sh:3-16,35-39` — header documents the incident it defends against (supervisor.c committed as a 278-line fragment) and the pipe-subshell pitfall it works around.
- `tools/sync-playos-protocol.sh:25-32,61-75` — one `MIRRORS` source of truth, a `--check` mode for CI, and `wayland-scanner` validation that catches malformed XML before it breaks every client build.
- `sdk/cmake/playos-toolchain.cmake:19-23` — `CMAKE_FIND_ROOT_PATH_MODE` `ONLY`/`NEVER` isolates the musl sysroot from host `/usr`.
- `sdk/scripts/build-device.sh:6-10` — `${VAR:?message}` gives early, clear failure instead of downstream garbage.
- `.gitignore:431-438` — generated SDK payloads scoped with a rationale ("a few hundred MB, machine-specific, reproducible"), not a bare path list.

## Weaknesses (ranked)

1. `sdk/scripts/build-device.sh:29-33` — `file` reports the interpreter but exits 0 even when glibc; the "must be musl" rule (`docs/sdk.md:96`) is never enforced. Cost: a silently-unusable device artifact — the exact failure the comment claims to guard against.
2. `docs/sdk.md:88-91` + `sdk/pkgconfig/playos.pc:10` — the example links host `gcc` against the device musl `libplayos.so` from `sdk/lib`, a glibc/musl mixed binary. Cost: onboarding produces broken binaries.
3. `sdk/scripts/build-emulator.sh:15` vs `:31`/`:39` — header says `PLAYOS_SDK` is "the playos-tools checkout", the code needs the `sdk/` dir. Cost: a misleading "Run export-sdk.sh" error.
4. `sdk/scripts/build-emulator.sh:72` — `GAME_ID` via a bare `sed` grabbing the first `"id"` key, no existence/schema check (against AGENTS golden rule 1). Cost: a nested/reordered `id` boots the wrong game.
5. `sdk/scripts/build-desktop.sh:38-46` — missing `bin/game` only warns and exits 0. Cost: a broken sample "succeeds"; same pattern in `build-device.sh:32-34`.
6. `tools/check-large-deletions.sh:47,49` — `|| echo 0` is dead code (the pipeline's status is `wc`'s, always 0). Cost: masks a typo'd range. Stylistic.

## Patterns

- **guard → build → report** shell pipeline with `set -eu` + `${VAR:?msg}` — consistent across all three `build-*.sh`.
- **single-source-of-truth registry with check/copy dual mode** (`MIRRORS`) — breaks down because the list is manual: a new mirror is silently missed.
- **`git diff --numstat` scan loop with threshold constants** (`check-large-deletions.sh:20-21`) — clean except the dead `|| echo 0`.
- **CMake toolchain with sysroot isolation** — correct except `link_directories()` (`playos-toolchain.cmake:27`).
- No C patterns apply (no state struct, no dispatch tables, no listener structs) — this repo is tooling, not runtime code.

## Honest note

The most misleading thing is the repo's identity: `AGENTS.md:5-7`, `README.md`, and `.github/copilot-instructions.md:3-6` describe a "packaging, project templates, build utilities, deployment, diagnostics, and SDK tooling" toolkit whose golden rule is emitting spec-conformant `.gpk` packages — but no packaging tool, template, or `.gpk` code exists anywhere in the tree. What is actually here is SDK scaffolding (three build scripts, one toolchain, two pkg-config files) plus two guard scripts.
