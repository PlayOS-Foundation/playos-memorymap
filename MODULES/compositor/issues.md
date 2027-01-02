# playos-compositor — issues

> **scope** open defect ledger for `playos-compositor`: severity, evidence, impact, status ·
> **last-verified** 2027-01-02 (COMP-01 fixed in S40; COMP-05/COMP-06 still open; COMP-08 added) · **source of truth** `playos-compositor/src/` and the review in
> [`CODE-REVIEW.md`](../../CODE-REVIEW.md) · **cost** ~1.0k tokens

All IDs are `open` except COMP-02 (`routed` to [`G-036`](../../08-gotchas.md)) and COMP-01
(`fixed` in Sprint 40 — per-output `struct playos_output` now owns its own frame/present/destroy
listeners, `src/compositor.c:74-84`). This is a defect ledger, not a change log.

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

Severities map from the review's ranking: COMP-01 is the one real multi-monitor bug; the rest are
debt. Each row's `Evidence` names the exact `file:line` to open before acting.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| COMP-01 | High | Multi-output list corruption: `frame`/`present` are single `wl_listener`s re-added per output; the 2nd output aliases the link into two lists, destroy removes from one | `compositor.c:671-676` | second connector (dock/multi-monitor) corrupts the signal list → crash/undefined teardown | fixed S40 (`struct playos_output`, `compositor.c:103,1144,1160,1233`) |
| COMP-02 | Medium | `playos_manager_v1` bind does no credential check; "whoever binds first wins" the shell/overlay role on a 0666 socket | [`G-036`](../../08-gotchas.md), `playos_manager.c:44`, `trusted_client.c:60` | game (uid 1001) could claim the shell/overlay role in the ~250 ms post-crash window | routed |
| COMP-03 | Medium | Foreground state machine + IPC JSON parser untested; headless/nested targets built but not `add_test`-ed and never call `wl_display_run` | `CMakeLists.txt:146-205`; CODE-REVIEW C7 ✅ | regressions in the event loop / state machine / trust gating pass CI unnoticed | open |
| COMP-04 | Low | Raw `fprintf(stderr)` bypasses `wlr_log`/`playos_diag_*`; `trusted_client.c:91` logs `wl_client_get_fd` as "pid" | `compositor.c:379,384,387,501,578`; `trusted_client.c:91` | split observability, ambiguous boot-log origin, wrong pid value | open |
| COMP-05 | Low | `PLAYOS_BACKEND` maps only `wayland`/`drm`; `nested` (and any typo) silently becomes headless | `main.c:13-18` | config typo yields the wrong renderer with no warning | open |
| COMP-06 | Low | Stale trust docblock claims env-var mechanism "to be replaced in Sprint 6/7"; `state_machine.c:179` says `GameExited` comes from init | `trusted_client.c:5-12`, `state_machine.c:177-181` | new maintainer builds the wrong mental model of the security boundary | open |
| COMP-07 | Low | File-scope globals (`g_compositor`, `diag_logfile`/`diag_initialized`) break the one-global-state convention | `compositor.c:38`, `diagnostics.c:13-14` | state outside `struct playos_compositor`, justification undocumented | open |
| COMP-08 | Low | Repo `AGENTS.md`/`README.md` stale ("Sprint 7 Complete", documents `nested` backend) | `playos-compositor/AGENTS.md:3,87` | onboarding reads the wrong scope; `renderer_gbm_egl.c` name vs. diagnostics role | open |

## Dependency between issues

- COMP-03 should land before any state-machine refactor (COMP-01 landed in S40).
- COMP-06 (doc fix) is a prerequisite for anyone touching `trusted_client.c` / G-036.
- COMP-05's wording in `AGENTS.md`/`README.md` must change when `nested` handling changes.

## Closing an issue

Change the code; add/adjust the host test (for COMP-03 `add_test` the headless/nested targets plus
a state-machine/IPC-parser unit test; for the rest a comment/doc fix where applicable); flip
`Status` to `fixed` and bump `last-verified` to the verification date.
