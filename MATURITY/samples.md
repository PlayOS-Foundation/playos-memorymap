# samples — maturity review (reference games)

> **scope** maturity and completeness review of `playos-samples` (reference games that define
> correct `libplayos` usage) · **last-verified** 2027-01-02 · **source of truth**
> [`MODULES/samples/`](../MODULES/samples/index.md) pages, [`CODE-REVIEW.md`](../CODE-REVIEW.md),
> `STATUS.md` parked checks, spot-checks of `playos-samples/` · **cost** ~0.8k tokens

**Verdict: largest documentation freshness gap; correctness debt unchanged (grade B−).** The
reference set grew to **21** samples (pages say 19/20). The canonical sample still has the
backgrounding bug, most samples still lack warning flags, and there is no behavioural test
harness.

## Shipped / evidence

- 21 sample directories: Raylib/C++ apps, `gl-wsi-demo`, `vulkan-wsi-demo`, `cloud-demo`, plus
  local-only `galaga-psp` (`playos-samples/AGENTS.md:3` is current). Recent additions include
  `controller-visualizer`, `cpp-demo`, `fog`, `metracker`, `rotating-squares`, `spotlight`.
- Per-sample `manifest.json` (`api_version: 1`), CI workflow and SDK `smoke.sh`/
  `validate-templates.sh` validation (build-focused).

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| SAMP-01 | High | open, confirmed | `sdk-reference/src/main.c:436-442` background branch does `WaitTime(0.05); continue;` without `EndDrawing()` (draw only at `:489` on active path) — contradicts `invaders`' documented `EndDrawing()` requirement; register updated to `:436-442`. |
| SAMP-02 | Medium | open, confirmed | Only `cpp-demo`, `gl-wsi-demo`, `vulkan-wsi-demo` pass `-Wall`; 17 of 20 release samples omit `-Wall -Wextra` (CODE-REVIEW C1). |
| SAMP-04/05/06/07/08 | Low–Medium | open, documented | Unchecked allocations; `printf`/`WindowShouldClose` in touch/osk demos; `invaders` duplicate `s_rng`; GLES claim drift; two input idioms (register; not all re-verified). |

## Completeness

- No `ctest`/behavioural harness for samples: builds are validated, runtime lifecycle
  (background/foreground, clean exit) is not.
- Lifecycle idiom duplication (~12×) is why the backgrounding contradiction spread — still
  unresolved (CODE-REVIEW C6).

## Page refresh (2027-01-02)

- [MODULES/samples/](../MODULES/samples/index.md) + [issues.md](../MODULES/samples/issues.md) refreshed: 21 samples, SAMP-01 citation `:436-442` (draw `:489`), SAMP-02 17/20 release samples, SAMP-03 all 21, `last-verified` 2027-01-02. Root workspace `AGENTS.md` §3 sample count is outside this repo.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **samples: canonical lifecycle helper** — one shared background/suspend idiom (or documented
  pattern), fix `sdk-reference` and the 10 `continue`-based samples, verify on host/device.
- **samples: warning-flag sweep** — add `-Wall -Wextra` to every sample and fix fallout.
- **samples: behavioural test harness** — headless smoke run per sample asserting clean exit,
  lifecycle behavior and manifest validity; refresh module page count/citations.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
