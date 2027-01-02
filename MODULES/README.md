# Modules

> **scope** one page per code-bearing repository, written for agents ·
> **last-verified** 2026-12-24 (all module pages re-checked against code; device-profiles added 2026-12-24) ·
> **source of truth** the code it describes · **cost** ~1k tokens
>
> These pages **supersede the repo-local `AGENTS.md` status headers**, which are stale in
> several repos (four of them claim "scaffold only" or "Sprint 7" while the code is far ahead).
> When this page and a repo's `AGENTS.md` disagree about *state*, this page wins; when they
> disagree about *house rules*, the repo's `AGENTS.md` wins.

## The eight modules

| Module | Installs | One line |
|---|---|---|
| [init](init/index.md) | `/init` | static musl PID 1: mounts, A/B pivot, IPC servers, supervision, sandbox |
| [compositor](compositor/index.md) | `playos-compositor` | wlroots 0.20 Wayland session, DRM/KMS, foreground state machine |
| [shell](shell/index.md) | `playos-shell` | controller-first UI (raylib OpenXMB + classic screens), survives game transitions |
| [platform-api](platform-api/index.md) | `libplayos.so.0` | the only C ABI games may use |
| [runtime](runtime/index.md) | `libplayos-trusted.a` + protocol XML | canonical Wayland XML, trusted control client |
| [refdistro](refdistro/index.md) | the image | Buildroot tree, packages, disk images, pins; also hosts overlay/installer/recovery/net |
| [samples](samples/index.md) | nothing | 19 reference games that define "correct API usage" |
| [tools](tools/index.md) | nothing | SDK build profiles, protocol-mirror sync, deletion guard |

## Cross-cutting feature pages

| Page | One line |
|---|---|
| [device-profiles](device-profiles.md) | per-device TOML profile contract → build-time exported image artifact → runtime loader/API → consumer mappings/quirks/diagnostics (Sprint 86–89) |
| [sdk](sdk/index.md) | SDK developer/AI-agent experience: layered build truth, unified `playos` CLI, standalone bundle/versioning, `.gpk` packaging/store, dev deploy loop, content/API/agent docs (Sprint 90–95) |
| [sdl3-porting](sdl3-porting.md) | SDL3 framework + `playos_sdl` bridge + SDK porting path; Taisei v1.4.6 worked example and verification matrix (Sprint 104–108) |

Maturity reviews and polish roadmaps for the OS and every module are indexed in
[`../MATURITY/README.md`](../MATURITY/README.md).

**Not modules** (no runtime code): `playos-spec` (contracts), `playos-memorymap` (this map),
`playos-reference-devices` (hardware notes and profile authoring source), `playos-cloud` /
`playos-marketplace` (spec and scaffolding), `playos-foundation` (website).

## The page contract

Every module page has the same sections in the same order, so you can jump by heading:

```
What it is            three lines, no history
Boundaries            what it owns, what it must never do
Where it sits         a mermaid graph of dependencies in and out
Entry points          file:line — where execution starts
Key files             table: path → role
Interfaces            exposes (sockets, headers, env) / consumes
Build, test, run      commands verified against the repo
State and invariants  the structs, and what a change must not break
Traps and known gaps  G-### links plus repo-specific hazards
Where to change what  task → file table
Read next             the specs and gotchas worth opening
```

Conventions: cross-repo paths are written as code (`` `playos-spec/src/…` ``), not links,
because a site built from this repo cannot resolve them. Links are used only inside
`playos-memorymap`.

## Reading order for a first task

1. [`AGENTS.md`](../AGENTS.md) — route by task.
2. [`../ARCHITECTURE.md`](../ARCHITECTURE.md) — how the modules fit and in what order they run.
3. The module(s) you will touch.
4. [`../STATUS.md`](../STATUS.md) if the question is "is this done".
5. [`../CODE-REVIEW.md`](../CODE-REVIEW.md) if the question is "is this code any good".
