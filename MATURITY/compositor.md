# compositor — maturity review (Wayland session, DRM/KMS)

> **scope** maturity and completeness review of `playos-compositor` (wlroots 0.20 Wayland
> session, DRM/KMS, foreground state machine, reserved buttons, OSK broker) ·
> **last-verified** 2027-01-02 · **source of truth**
> [`MODULES/compositor/`](../MODULES/compositor/index.md) pages,
> [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-compositor/src/` · **cost** ~1.1k tokens

**Verdict: functionally complete and shipping (grade B−).** The session, DRM/KMS ownership,
foreground state machine, reserved-button interception, GPU discovery, display policy and OSK
broker are device-validated. Maturity is held back by an unenforced `playos_manager_v1` trust
check and an event loop/state machine with no CI tests.

## Shipped / evidence

- DRM/KMS + `wayland`/`headless` backends, scene graph, xdg-shell, screencopy, OSK text broker,
  per-output display policy (S40 fix present: per-output listeners at `compositor.c:103`),
  boot-splash first frame, PERF stats (`fps shell=N game=M present…`).
- GPU discovery via `drmGetDevices2()` + pure scoring (`gpu_score.c`); fallback
  DRM→SimplEDRM→headless; first-frame rule; reserved buttons consumed at the seat layer.
- Host ctest: `gpu-select`, `perf-stats`, `paths` (3 suites).

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| COMP-02 / G-036 | Medium | open, confirmed | `playos_manager_bind()` (`src/playos_manager.c:44-59`) does no `SO_PEERCRED` check; `compositor.c:714` docblock claims enforcement that is not there; `trusted_client.c` only rejects a second claim. |
| COMP-03 | Medium | open, confirmed | `compositor-headless-test`/`compositor-nested-test` are built but not `add_test`-ed and never call `wl_display_run` (`CMakeLists.txt:201,260`); state machine, IPC JSON parser and trust gating are untested in CI. |
| COMP-06 | Medium | open, confirmed | `trusted_client.c:5-12` still describes an obsolete "Sprint 2 env var" mechanism; the real boundary is `wl_client_get_credentials` (`:87-112`) — misleading in a security-sensitive file. |
| COMP-04 | Low | open | `fprintf(stderr)` bypasses the logging layer in several files; `trusted_client.c` logs an fd as "pid". |
| COMP-05 | Low | open, confirmed | `PLAYOS_BACKEND` maps only `wayland`/`drm` (`main.c:14-18`); `nested` and typos silently become headless (repo AGENTS.md still documents `nested`). |
| COMP-07 | Low | open | Extra globals (`g_compositor`, `diag_logfile`/`diag_initialized`) break the one-state-struct convention. |
| COMP-08 | Medium | open, confirmed | **xdg-toplevel fullscreen state not advertised.** `game-window-contract.md` tells clients to call `xdg_toplevel_set_fullscreen`, but the compositor only sends output-size `set_size`; SDL/raylib therefore report `SDL_WINDOW_FULLSCREEN` false despite an output-sized surface (Taisei needed a patch; S148 workaround). Add the fullscreen configure state for the game role (spec + test). |

## Completeness

No missing capability versus the compositor contract; S100 DRM-panic and S125 power/display
work landed after the module pages and are documented in `STATUS.md` (not re-verified here).
Gaps are security enforcement, tests and documentation.

## Stale claims to refresh in [MODULES/compositor/](../MODULES/compositor/index.md)

- `issues.md` COMP-01 "fixed" cites `compositor.c:74-84`; the per-output struct/listeners are
  at `compositor.c:103,1144,1160,1233`.
- Module page `last-verified` 2026-12-24; repo `AGENTS.md` backend wording contradicts code.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **compositor: trust boundary enforcement** — add the `SO_PEERCRED` gid check at
  `playos_manager_bind`, fix stale trust docblocks, tests for trusted/untrusted binders.
- **compositor: state-machine test coverage** — register headless/nested targets with `add_test`
  and add unit tests for state transitions, IPC JSON parsing and first-frame rule.
- **compositor: backend/config hygiene** — reject unknown `PLAYOS_BACKEND` values with a clear
  error instead of silent headless; route stderr prints through the logging layer.
- **compositor: advertise xdg fullscreen state for game surfaces** — send the xdg-toplevel
  fullscreen configure state (and update `game-window-contract.md` + tests) so SDL/raylib
  games see true fullscreen; coordinate with `sdk: playos_sdl parity` / `session --size`.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
