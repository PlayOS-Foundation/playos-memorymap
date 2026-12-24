# playos-init — development quality

> **scope** how good this module's code is: grades, strengths, weaknesses, patterns, and the thing that misleads readers ·
> **last-verified** 2026-12-24 (host suite count refreshed; grades from the 2026-11-12 review) ·
> **source of truth** [`CODE-REVIEW.md`](../../CODE-REVIEW.md) scorecard + per-module review, re-verified against the source where marked ✅ ·
> **cost** ~1.5k tokens

Grades are `A`…`F`; `C` = "acceptable with known debt". ✅ = the reviewer re-read the source; ⚠ = reviewer judgement not independently confirmed (none for this module).

## Grades

| Dimension | Grade | Why |
|---|---|---|
| Structure & layering | C | clean `main`/`mount`/`supervisor`/`security`/`ipc` split, but three god-files (`supervisor.c` 2174 L, `mount.c` 1903, `ipc_handler.c` 1381) and globals outside the state struct |
| Readability | B | genuinely useful comments (boot/mount "war stories"); long functions and duplicated helpers cost it |
| Error handling | C | warn-only sandbox/manifest, best-effort everywhere, unvalidated `game_id`, no escalation on the normal stop path |
| Resource management | B | FDs closed on all traced paths (`mount.c`, `update.c`, `security/`); few leaks |
| Conventions | B− | single-global-struct rule broken in 3–4 places; JSON/restart/monotonic helpers duplicated |
| Tests | B− | clean linker seams + real host coverage, but `test_security` skips seccomp on sandboxed hosts and IPC/server/supervisor have no unit tests |
| Docs | B | excellent inline rationale + header docs; no ADR-style invariant doc for the IPC wire or boot machine |
| **Overall** | **B−** | |

## Strengths

- **Sandbox order documented and enforced** — `sandbox.c:66-74` fixes the exact
  no-new-privs → Landlock → credential-drop → seccomp sequence, and the drop hard-fails
  (`security.h:44-46`).
- **Data-driven Landlock allowlist** — the path table lives in `security.h:52-70` and is applied
  in `landlock.c:96-109`, so adding a path is a table edit, not control flow.
- **Defensive IPC framing** — `ipc/ipc_framing.c:40-98` validates magic, length and frame
  completeness before parsing the body.
- **Constant-time HMAC** — `update.c:60-67` avoids `memcmp` on the dev-signed bundle.
- **Clean test seams** — `src/init.c` is split out of `main.c`; `test_boot_slot.c:33-40` injects
  `playos_find_partition_by_label`; `update_apply_at` (`update.c:406`) is testable. Host tests cover
  `boot.json` and bundle parse/verify ✅. Durable `boot.json` writes (tmp + fsync + rename, `boot_slot.c:222-250`) and the single-pass payload stream (`update.c:257-273`) round it out.

## Weaknesses (ranked)

1. **`game_id` → path, no validation** — `supervisor.c:1666` checks only empty + length, then
   `snprintf` into `/data/games|saves|cache/%s` (`:1714,1743,1816-1818`) and
   `/data/log/game-%s-stderr.log`; `landlock.c:107` repeats the interpolation. ✅ no `/` or `..`
   rejection anywhere. Costs: the one real path-traversal hole in the module.
2. **No SIGTERM→SIGKILL escalation on the normal game-stop path** — the TODO at
   `supervisor.c:1953` (`S1-T6`); `PLAYOS_GAME_EXIT_TIMEOUT_MS` (`init.h:30`) is defined but never referenced. A stuck game leaves the machine in `GAME_STOPPING`. `shutdown.c:46-68` already
   implements the 2 s-then-SIGKILL pattern that could be reused. Costs: user-visible hang.
3. **`ApplyUpdate` synchronous in PID 1's poll loop** — `ipc_handler.c:1031` calls `update_apply()`
   inside `read_and_dispatch` → `playos_ipc_server_poll`; slow flash stalls reaping, thermal, and
   lifecycle. Costs: system-wide pause mid-update.
4. **Restart policy copy-pasted ~7×** — `compositor_should_restart` (`supervisor.c:644`),
   `shell_should_restart` (`:674`), `overlay_should_restart` (`:868`), `installer_should_restart`
   (`:970`), `ssh_should_restart` (`:1479`), `net_should_restart` (`:281`) + 3 net daemons; plus
   `monotonic_ms()` triplicated (`supervisor.c:42`, `main.c:69`, `thermal.c:41`). ✅ Costs: any
   policy change must be made 8 times or silently diverge.
5. **JSON helpers duplicated with divergent bounds** — `json_string_field` at `ipc_handler.c:120`
   and `supervisor.c:1559`, reimplemented again in `boot_slot.c:44/75`, `update.c:71/105`,
   `thermal.c:287`. ✅ Costs: bounds bugs on untrusted input, fixed once at a time if at all.
6. **Silent manifest truncation** — `manifest_buf[4096]` (`supervisor.c:1719`) and `read_whole_file`
   (`supervisor.c:1541-1551`) truncate at 4095 bytes with no overflow detection. Costs: an
   oversized manifest is accepted half-parsed (low, but on untrusted input).

## Patterns

- **Single global state struct** — `struct playos_init_state g_state` (`main.c:39`) is the
  dominant pattern. **Breaks** at `supervisor.c:131` (`g_net`), `update.c:318`
  (`s_update_in_progress`), `audio_debug.c:28-29`, `thermal.c:320-322`. `g_got_sigchld`
  (`supervisor.c:82`) is the acceptable SIGCHLD idiom.
- **Structured logging** — `playos_ipc_log`/`playos_log_write` everywhere; no `fprintf(stdout)`
  in supervised components.
- **Explicit state machines** — per-launch token + `GAME_NONE/STARTING/RUNNING/STOPPING`; sound
  but incomplete (the stop path lacks escalation — weakness 2).
- **Hand-rolled "Sprint 1" JSON parser** — one per file, no shared helper (weakness 5).
- **Durable writes** — tmp + fsync + rename, but only for `boot.json` (`boot_slot.c:222-250`).

## Honest note

Extensive good inline comments plus pervasive `Sprint N-Tx` tags make the code read as fully
implemented when several tagged items are stubs, warn-only, or disabled — most visibly warn-only
manifest signature (`manifest_verify.c:1-14`), the EFI update write stub (`update.c:445-447`),
and the stop-path escalation TODO (`supervisor.c:1953`) despite a working near-identical version
in `shutdown.c`. Trust the code and the ✅ marks, not the tag names.
