# 06 — Coding conventions

> **scope** the cross-repo C rules; repo-local rules live in each repo's `AGENTS.md` ·
> **last-verified** 2026-12-24 · **source of truth** the code + root `AGENTS.md` ·
> **cost** ~1k tokens

These apply to every C repository. Where a repo's `AGENTS.md` adds rules, both apply; where
they conflict, the stricter one applies and the other should be fixed.

## Language

- **C99 only.** No C11 atomics, no VLAs. Comment style may vary between files but must be
  consistent inside a file.
- `-Wall -Wextra` everywhere, `-Wpedantic` in `playos-init`. **Zero new warnings.**
- musl-compatible. `playos-init` is **static** (no shared libs, no NSS, no `getgrnam`).

## Naming

| Scope | Convention | Example |
|---|---|---|
| Public API | `playos_` prefix | `playos_input_get_controller_state()` |
| Internal symbols | `playos__` double underscore | `playos__backend_open()` |
| IPC symbols | `playos_ipc_` prefix | `playos_ipc_send()` |
| Shell screens | `screen_NAME_enter/update/draw()` | `screen_home_draw()` |
| Constants / macros | `PLAYOS_` UPPER_SNAKE | `PLAYOS_API_VERSION` |

## State and memory

- **One global mutable state struct per process** (`struct playos_init_state g_state`,
  `struct playos_compositor c`, …). No other global mutable variables.
- **No dynamic allocation in hot paths** (input polling, audio write, render loop).
  Manifest/update parsing may allocate, but must free.
- No `exit()`/`abort()` except on unrecoverable init failure. Games and the shell are killed
  by the supervisor, not by self-destructing.

## Process rules

- `playos-init` is PID 1: never exits on child failure; supervise and restart.
- Drop privileges **before `exec`**, never after (sandbox ordering, `07-security.md`).
- Log through `playos_ipc_log()` / `playos_log_write()` / the component's logging API — not
  `fprintf(stdout)` in supervised components. Keep child stderr line-buffered.

## UI rules

- All dimensions are **fractions of screen size**, never hardcoded pixels.
- Controller-only navigation: B is always back, A is select.
- LVGL is used **only by the overlay OSK** (`playos-lvgl`); the shell has been raylib-only since
  Sprint 28 (ADR-0014/0018). LVGL's pixel format is **BGR in memory** while raylib's RGB888 is
  RGB (see `08-gotchas.md` before touching pixel uploads).

## Workflow

1. Read the sprint in `playos-spec/src/sprints/` and the relevant ADR (`ADRS.md`).
2. Change the spec in the same change set (task grid, acceptance criteria).
3. Implement; add host tests where feasible.
4. Build + `ctest` ([`RECIPES/01`](RECIPES/01-run-host-tests.md)); zero new warnings.
5. Bump `versions.lock` if the image consumes it ([`RECIPES/06`](RECIPES/06-bump-versions-lock.md)).
6. Commit **per repository**, push to `main`.

## Commit style

```
<subsystem>: <imperative summary>

- what / why, when not obvious (optional)
```

Examples: `init: sandbox game launch (S12)`, `compositor: intercept reserved buttons`,
`spec: Sprint 18 status`, `map: G-014 LVGL BGR upload`.

## Security rules

- Never commit production secrets. Dev keys only under `playos-refdistro/keys/dev/`.
- Anything a game can influence is untrusted input: manifest fields, `game_id`, save paths,
  profile ids. Validate before building a filesystem path from it.
- New sandbox paths go through the data-driven construction in
  `playos-init/src/security/landlock.c`; adding one requires a spec update and a host test.
