> **License:** see [`README.md`](README.md) `## License`, `LICENSE` and `NOTICE`/`THIRD_PARTY_NOTICES.md`.

# AGENTS.md — playos-memorymap

> **scope** entry point and routing rules for the PlayOS memory map ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/` (what), `versions.lock` (which commits), this repo (where + state + how) ·
> **cost** ~2.9k tokens

This file exists so that a question costs **two reads** (this file + one target) and under
~3k tokens; a symptom question costs three — router → `INTENTS.md` → entry — and ~3.7k. If you
find yourself reading four files to answer one question, the routing table is wrong — fix it
here.

## 1. Precedence when anything disagrees

1. `playos-spec/src/**` — what the system must do
2. `playos-refdistro/versions.lock` — which commits the image actually contains
3. the code — what it actually does
4. this map — where things live, what state they are in, how to run them
5. `<repo>/AGENTS.md` — repo-local rules (several are stale; see §7)

Rank 4 disagreeing with 1–3 means the map is wrong. Fix it in the same change set; do not
annotate the wrong claim.

## 2. Route by task

| You are asked to… | Read | Then |
|---|---|---|
| learn what is done / what is next / what is parked | [`STATUS.md`](STATUS.md) ~3.4k | [`05-sprint-status.md`](05-sprint-status.md) for one sprint's evidence |
| find "why is it like this" for an architecture decision | [`ADRS.md`](ADRS.md) ~1.8k | the ADR in `playos-spec/src/adr/` |
| run tests / build an image / flash a device / bump pins | [`RECIPES/`](RECIPES/README.md) | the one recipe |
| work out why something is broken or behaves oddly | [`INTENTS.md`](INTENTS.md) ~2.4k | the `G-###` entry in [`08-gotchas.md`](08-gotchas.md) index (~3.4k), then its `GOTCHAS/` page |
| find which repo/path owns a feature | [`03-repositories.md`](03-repositories.md) ~1k | the repo's own `AGENTS.md` |
| understand how the pieces fit, or one module in depth | [`ARCHITECTURE.md`](ARCHITECTURE.md) ~2.6k | [`MODULES/`](MODULES/README.md) — one page per code repo |
| assess code quality, or decide what to fix first | [`CODE-REVIEW.md`](CODE-REVIEW.md) ~3.3k | the module page for the repo |
| decide what to polish/mature next on the OS or a module | [`MATURITY/README.md`](MATURITY/README.md) ~1.1k | OS review [`playos-maturity.md`](playos-maturity.md) ~3k + [`playos-roadmap.md`](playos-roadmap.md) ~1.5k; shell [`MODULES/shell/maturity.md`](MODULES/shell/maturity.md) ~5k |
| plan ARM/ARM64 device support (not a 2027 target; triggers + phases) | [`arm-roadmap.md`](arm-roadmap.md) ~3.2k | `playos-spec/src/device-roadmap.md` §2.3 |
| support runnable glibc Linux games/apps on PlayOS (guest runtime, system musl-only) | [`glibc-guest-runtime-roadmap.md`](glibc-guest-runtime-roadmap.md) ~2.7k | `playos-spec/src/sprints/Sprint-174.md` |
| plan emulator/simulator support and adoption (roadmap only; integration model open) | [`emulation-roadmap.md`](emulation-roadmap.md) ~2.7k | `playos-spec/src/emulation-roadmap.md` |
| see every track/gate in one place, or decide what next | [`foundation-roadmap.md`](foundation-roadmap.md) ~3.9k | [`STATUS.md`](STATUS.md) §Next up |
| change boot, mounts, IPC, supervision, sandbox | [`02-architecture.md`](02-architecture.md) ~1.5k | `playos-init/src/`, `playos-spec/src/security-model.md` |
| change rendering, input intercept, OSK | [`02-architecture.md`](02-architecture.md) | `playos-compositor/src/`, ADR-0004/0013 |
| change the game-facing API | [`RECIPES/08-add-public-api-symbol.md`](RECIPES/08-add-public-api-symbol.md) | `playos-platform-api/include/playos/` |
| understand or change hardware device profiles / portability | [`MODULES/device-profiles.md`](MODULES/device-profiles.md) ~2.5k | `playos-reference-devices/AGENTS.md`; sprints 86–89 in `playos-spec` |
| work on SDK tooling/docs/templates, packaging, or AI-agent game developer experience | [`MODULES/sdk/index.md`](MODULES/sdk/index.md) ~2.7k | `playos-tools/AGENTS.md`; sprints 90–95 in `playos-spec` |
| enable or tune ROG Ally-specific Linux 7.4 features (ASUS WMI/Armoury, suspend/S0i3, battery/TDP, Bluetooth, DRM panic) | `playos-spec/src/sprints/Sprint-96.md`–`Sprint-100.md` | `playos-refdistro/br2-external/board/ally/linux.config`; roadmap Lane N |
| change the OS image, packages, kernel, defconfigs | [`10-build-system.md`](10-build-system.md) ~2.7k | `playos-refdistro/br2-external/` |
| spec a new sprint, or change what should be built | `playos-spec/src/sprints/_TEMPLATE.md` | [`RECIPES/11-write-a-sprint.md`](RECIPES/11-write-a-sprint.md) |
| onboard a human, or get the 10-minute version | [`README.md`](README.md) | [`ONBOARDING.md`](ONBOARDING.md) |
| resume autonomous work after a break | [`STATUS.md`](STATUS.md) §Next | [`09-next-steps.md`](09-next-steps.md) |

Never read `05-sprint-status.md` end to end (9.6k tokens); read the `08-gotchas.md` index (3.4k) and only the `GOTCHAS/` page you need. Grep
for the sprint number or the `G-###` from `INTENTS.md`.

## 3. What is in here

| File | Holds | Cost | Last verified |
|---|---|---|---|
| `AGENTS.md` | routing, rules, freshness contract | ~2.9k | 2027-01-02 |
| `README.md` | human door: what PlayOS is, how to use this map | ~0.7k | 2026-12-24 |
| `CONTRIBUTING.md` | licensing, contribution terms, PR expectations | ~0.2k | 2027-01-02 |
| `STATUS.md` | **the only status**: tracks at a glance, pins vs HEAD, parked-check index, next | ~3.4k | 2027-01-02 |
| `STATUS-ARCHIVE-1.md` … `-5.md` | archived per-sprint evidence table (5 parts, ≤9.1k each) | ~9k each | 2027-01-02 |
| `STATUS-ARCHIVE-PARKED.md` | full text of every parked check | ~4.8k | 2027-01-02 |
| `STATUS-ARCHIVE-PINS.md` | full per-sprint pin/HEAD notes | ~2.9k | 2027-01-02 |
| `STATUS-ARCHIVE-NOTES.md` | historical completed-track and best-order notes | ~3.6k | 2027-01-02 |
| `INTENTS.md` | symptom / question → destination | ~2.4k | 2027-01-02 |
| `ADRS.md` | 22 decisions, what each one forbids you | ~1.8k | 2026-12-25 |
| `ARCHITECTURE.md` | system context, boot, game lifecycle, IPC, storage, updates, build — mermaid | ~2.6k | 2026-12-24 |
| `MODULES/` | one page per code repo: boundaries, entry points, interfaces, invariants, gaps; cross-cutting pages include `device-profiles.md`, `sdl3-porting.md` and `sdk/{index,current-state,target-design}.md` | ~1.5k each | 2026-12-24 (sdk 2026-12-28) |
| `CODE-REVIEW.md` | quality grades, cross-cutting defects, ranked fixes | ~3.3k | 2026-12-24 (counts; snapshot body 2026-11-12) |
| `MATURITY/` | maturity review index + lightweight per-module reviews (2027-01-02: init, compositor, platform-api, runtime, refdistro, samples, tools, sdk, device-profiles, sdl3-porting; sdk review 2.4k) with sprint placeholders; OS review `playos-maturity.md`, shell `MODULES/shell/maturity.md` | ~0.8k–2.4k each | 2027-01-02 |
| `playos-maturity.md` | OS maturity review, completeness snapshot, evidence and proposed polish sprints S159+ | ~3.7k | 2027-01-02 |
| `playos-roadmap.md` | PlayOS maturity/polish roadmap in three phases + module polish sprint placeholders | ~3.1k | 2027-01-02 |
| `sdk-roadmap.md` | PlayOS SDK maturity roadmap in four phases + bundled-framework policy + sprint placeholders (placeholders only) | ~2.4k | 2027-01-02 |
| `arm-roadmap.md` | ARM64 device support initial roadmap: verdict, triggers, phases A0–A6, effort, hardware, risks | ~3.2k | 2027-01-02 |
| `glibc-guest-runtime-roadmap.md` | glibc guest runtime: musl-only system, runtime package + compat root + SDK profile, phases G0–G6, effort, risks | ~2.7k | 2027-01-02 |
| `emulation-roadmap.md` | emulator/simulator support roadmap: legal floor, D1 integration model open, waves E0–E3, enablers, effort, gates | ~2.7k | 2027-01-02 |
| `foundation-roadmap.md` | consolidated PlayOS Foundation roadmap: all tracks, state, phases, gates, decisions, effort roll-up | ~3.9k | 2027-01-02 |
| `RECIPES/` | trigger-driven procedures, six fixed fields each | ~0.5k each | 2026-12-25 |
| `01-overview.md` | what PlayOS is, hardware, glossary | ~0.7k | 2026-12-24 |
| `02-architecture.md` | boot, process tree, IPC, storage, sandbox | ~1.3k | 2026-12-24 |
| `03-repositories.md` | the 14 repos and which one owns what | ~1.2k | 2026-12-24 |
| `04-build-and-test.md` | command quick reference (detail lives in recipes) | ~1k | 2026-12-24 |
| `05-sprint-status.md` | **chronological sprint log** — evidence, not current state (entries cover Sprints 0–16; later evidence is in `STATUS-ARCHIVE-*.md`) | ~9.8k | 2026-12-24 |
| `06-conventions.md` | C99, naming, state, commits | ~0.9k | 2026-12-24 |
| `07-security.md` | trust zones, sandbox, Landlock/seccomp, IPC boundary | ~2.4k | 2026-12-27 |
| `08-gotchas.md` | `G-001`…`G-060` symptom index; full entries in `GOTCHAS/` | ~3.4k | 2027-01-02 |
| `GOTCHAS/*.md` | full `G-###` write-ups, ten entries per page (01–51 ranges) | ~3.4k each | 2027-01-02 |
| `09-next-steps.md` | parked checks, open follow-ups, validation loop | ~1.2k | 2026-12-24 |
| `10-build-system.md` | Stage A/B/C image build internals | ~2.7k | 2026-12-24 |
| `tools/check-map.sh` | acceptance harness for this repo | — | 2027-01-02 |

## 4. The freshness contract

Every file in this repo starts with:

```markdown
> **scope** … · **last-verified** YYYY-MM-DD · **source of truth** … · **cost** ~Nk tokens
```

- **`last-verified`** means someone checked the claims against code/spec/`versions.lock` on
  that date. Editing prose without checking facts does not bump it; checking does.
- **`cost`** is measured (`wc -c` ÷ 4), not guessed. Keep the heaviest files out of the
  default path.
- After any change: `tools/check-map.sh`.

## 5. Rules for editing this repo

1. **No spec duplication.** State *where* and *how*, never *what the system must do*. Link.
2. **`STATUS.md` is the only status.** `05-sprint-status.md` is an append-only log. Never
   add "current state" prose to the log, and never let `STATUS.md` grow a narrative.
3. **A new gotcha gets a `G-###`** — next free number, symptom-first title, one row in the
   index at the top of `08-gotchas.md`, and an `INTENTS.md` entry if it is greppable by symptom.
   Recipe: [`RECIPES/10-add-gotcha.md`](RECIPES/10-add-gotcha.md).
4. **A new procedure gets a recipe**, not a paragraph in `04` or `10`.
5. **Deleting a stale claim beats annotating it.** History lives in git.
6. **Fix the map when it lies to you**, in the same commit as the discovery.
7. **Cross-repo references are absolute GitHub URLs** (`https://github.com/PlayOS-Foundation/playos-spec/blob/main/...`),
   or plain code paths in backticks. Never a repo-relative link like `../playos-spec/x.md`:
   it resolves on disk and in a checkout, but the rendered site serves one repository, so the
   link 404s and the build warns on every run.

## 6. Verify the map

```sh
tools/check-map.sh          # headers, dates, links, STATUS table, recipe fields, G-ID uniqueness
tools/token-audit.sh        # real per-file cost; paste the table into §3 if it moved
tools/serve-map.sh          # render the map in a browser (mkdocs, 127.0.0.1:8765)
```

## 7. Known limits (read before trusting a pointer)

- The agent memory store (namespace `playos`) is **not** authoritative: 20 "Sprint Status"
  entries, latest from 2026-08-24. `STATUS.md` is the status.
- Several repo `AGENTS.md` files predate September 2026 and overstate/understate state
  (`playos-samples` says no samples exist; `playos-compositor` describes Sprint 7). The root
  `/home/nikmes/playos/AGENTS.md` is
  workspace-level and is not a repository; verify its claims against the repos.
- `10-build-system.md` is partly historical: `make help` and the Makefile win.
