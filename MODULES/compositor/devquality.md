# playos-compositor — development quality

> **scope** quality assessment of `playos-compositor`: grades, strengths, weaknesses, patterns ·
> **last-verified** 2026-12-24 (two test targets now; grades from the 2026-11-12 review) · **source of truth** the review in
> [`CODE-REVIEW.md`](../../CODE-REVIEW.md), claims re-read in `playos-compositor/src/` ·
> **cost** ~1k tokens

Assessment from the 2026-11-12 read-only review; grades are judgement, the evidence columns are
what matter.

## Grades

| Dimension | Grade | Why |
|---|---|---|
| Structure | B | single state struct, clean subsystem split — two file-scope globals break it |
| Readability | B | discovery separated from decision; the fallback ladder reads top-to-bottom |
| Errors | C+ | raw `fprintf` bypasses logging; `nested` silently becomes headless |
| Resources | B− | explicit teardown, pre-inited links — the multi-output listener corruption |
| Conventions | C+ | naming held, but the one-global-state and logging rules are broken |
| Tests | C− | `gpu-select` + `perf-stats` registered; headless/nested built but never run |
| Docs | B | mostly current — the trust docblock and `AGENTS.md` mislead |
| **Overall** | **B−** | readable and disciplined, undermined by unenforced conventions and copy-paste |

## Strengths

- `compositor.c:174-219` — `compositor_probe_drm_card` separates discovery from decision; the
  GPU-open failure path is readable.
- `compositor.c:250-257` — layered DRM → software → headless fallback with a bounded
  10 × 500 ms GPU-discovery retry.
- `gpu_score.c:1-53` + `tests/test_gpu_select.c:1-121` — pure, fully unit-tested GPU scoring, the
  one of two ctest-registered tests (`gpu-select`, `perf-stats`).
- `input.c:431` — discrete-input activity counting (anti-drift; raw evdev traffic is never an
  idle signal).
- `compositor.c:571-686` — first-frame rule documented *and* enforced; listener links pre-inited
  for safe `wl_list_remove`.

## Weaknesses (ranked worst-first)

1. `compositor.c:671-676` — `frame`/`present` are single `wl_listener`s re-added per output; a
   second output aliases the link into two lists, destroy removes from one. Latent on handhelds,
   a real crash on a dock — fixed in S40 by per-output `struct playos_output` listeners →
   `issues.md` COMP-01 (fixed).
2. `trusted_client.c:5-12` + `state_machine.c:177-181` — stale docblocks misdescribe the trust
   mechanism and the `GameExited` source. Misleads exactly where correctness matters most.
3. Raw `fprintf(stderr)` bypasses `playos_diag_*`/`wlr_log` at `compositor.c:379,384,387,501,578`,
   `drm_backend.c:53,65`, `output_modes.c:51,132`, `readiness.c:21`, `main.c:32`.
4. `main.c:13-18` — `PLAYOS_BACKEND` maps only `wayland`/`drm`; `nested` (documented) and any typo
   silently become headless.
5. `compositor.c:38` (`g_compositor`) + `diagnostics.c:13-14` (`diag_logfile`/`diag_initialized`)
   break the one-global-state convention without a documented justification.
6. `CMakeLists.txt:146-205` — `compositor-headless-test`/`compositor-nested-test` built but never
   `add_test`-ed; each does start → `sleep(2)` → terminate → destroy, so the event loop never runs.

## Patterns

- **Single state struct** — held by `struct playos_compositor`, broken only by the two globals in W5.
- **wlroots listener structs** — idiomatic, except the multi-output single-listener bug (W1).
- **Dispatch-by-message-type** — `compositor_ipc.c:140-167` switch on the JSON `type`.
- **vtable/interface dispatch** — `playos_manager_implementation`, `playos_overlay_implementation`,
  `text_implementation`; loosened at `text_input.c:143` (passes `c` as user-data).
- **Callback/backend-selection table** — `main.c` + `compositor.c:241-376`; note
  `renderer_gbm_egl.c` is now diagnostics-only despite its name.
- **Polling loop** — `wl_display_run` + GPU retry + IPC reconnect timer.

## Honest note

The top of `trusted_client.c:5-12` still claims trust is a "temporary Sprint 2 environment-variable
mechanism to be replaced in Sprint 6/7", when the real boundary (`wl_client_get_credentials` +
destroy-listener handshake at `trusted_client.c:87-112`) is permanent. A new maintainer reads the
most security-sensitive file as scaffolding. Fix this before anyone touches the trust path (G-036).
