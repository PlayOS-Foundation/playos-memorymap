# playos-init — issue register

> **scope** actionable defects in `playos-init`, with severity, evidence, impact, status ·
> **last-verified** 2026-12-24 (INIT-01/02/03/07 re-checked: still present; others unchanged) ·
> **source of truth** [`CODE-REVIEW.md`](../../CODE-REVIEW.md) cross-cutting findings + source reads ·
> **cost** ~1k tokens

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| INIT-01 | Critical | `game_id` spliced into `/data/games\|saves\|cache/%s` with no `/`/`..` rejection | `supervisor.c:1666` (+ `:1714,1743,1816-1818`, `ipc_handler.c:606`, `landlock.c:107`) | path escape out of the game dirs; gated today by the `0660` socket, one feature from live | open |
| INIT-02 | High | no SIGTERM→SIGKILL escalation on the normal game-stop path | `supervisor.c:1953` (TODO `S1-T6`); `init.h:30` defined but unreferenced | stuck game hangs in `GAME_STOPPING`; user must power-cycle | open |
| INIT-03 | High | `ApplyUpdate` runs synchronously inside PID 1's poll loop | `ipc_handler.c:1031` | slow flash stalls reap/thermal/lifecycle for seconds; system-wide pause mid-update | open |
| INIT-04 | Medium | restart policy copy-pasted ~7×, `monotonic_ms()` triplicated | `supervisor.c:644,674,868,970,1479,281`; `supervisor.c:42`, `main.c:69`, `thermal.c:41` | policy changes made 8× or diverge silently | open |
| INIT-05 | Medium | hand-rolled JSON helpers duplicated with divergent bounds on untrusted input | `ipc_handler.c:120` vs `supervisor.c:1559` (+ `boot_slot.c:44/75`, `update.c:71/105`, `thermal.c:287`) | one bounds fix misses the other copies | open |
| INIT-06 | Medium | seccomp half of the sandbox self-test degrades to warn-and-continue on hosts that refuse `PR_SET_SECCOMP` | `security.h:44-46` (+ `tests/security_selftest.c`) | the seccomp deny-list path is only proven in QEMU/on-device; host `ctest` can pass with seccomp absent | routed |
| INIT-07 | Low | manifest read silently truncates at 4095 bytes | `supervisor.c:1719` (`manifest_buf[4096]`), `supervisor.c:1541-1551` | oversized manifest accepted half-parsed, no error | open |
| INIT-08 | Low | globals outside `struct playos_init_state` | `supervisor.c:131`, `update.c:318`, `audio_debug.c:28-29`, `thermal.c:320-322` | breaks the single-state-struct convention; complicates reasoning | open |

## Dependency between issues

Fix INIT-04 + INIT-05 first (extract one `should_restart()`, one `monotonic_ms()`, one
`json_field()` into a shared internal header), because INIT-01's `valid_game_id()` belongs in that
same header and INIT-02 reuses the `shutdown.c:46-68` escalation pattern without touching the
duplicated code. Then INIT-01 (the only real path-traversal hole), then INIT-02, then INIT-03
(largest — needs a worker or state machine). INIT-06 resolves itself when any QEMU/device run
exercises seccomp; INIT-07 and INIT-08 are cleanup to fold in whenever a file is already open.
Nothing here is `fixed` yet — every row's evidence is a live source location. The 2026-12-24
pass re-confirmed the cited defects in `supervisor.c`/`ipc_handler.c` (INIT-01 `valid_game_id`
absent; INIT-02 `TODO S1-T6` no game-stop escalation; INIT-03 synchronous `update_apply`;
INIT-05 duplicated helpers; INIT-07 `manifest_buf[4096]`).

## Closing an issue

1. Change the code (smallest correct fix in the owning file above).
2. Add or adjust the host test so the fix is pinned (under `tests/`, run by `ctest`).
3. Flip `Status` to `fixed` and bump this page's `last-verified`.
