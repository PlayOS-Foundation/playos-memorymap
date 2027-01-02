# init — maturity review (PID 1, boot, supervision, updates, sandbox)

> **scope** maturity and completeness review of `playos-init` (static musl PID 1) ·
> **last-verified** 2027-01-02 · **source of truth** [`MODULES/init/`](../MODULES/init/index.md)
> pages, [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-init/src/` · **cost** ~0.9k tokens

**Verdict: mature with debt (grade B−).** The most battle-tested core module: boot flow, A/B
slots, 3-strike rollback, device-signed updates, the sandbox ordering, IPC servers and
supervision are device-validated. Remaining gaps are hardening and verification, not missing
capabilities.

## Shipped / evidence

- A/B boot pivot, `boot.json` 3-strike rollback, dev-signed `.playosb` updates — device-validated
  (Ally + QEMU; live-USB flash/on-device rollback re-checks parked, §Parked 15/17).
- Sandbox in exact order `NO_NEW_PRIVS` → Landlock → credential drop → seccomp → `chdir`/`exec`
  (`src/security/`); `control.sock`/`compositor.sock` IPC servers; per-game lifecycle pipe.
- Host `playos-session` integration (S135); ~19–20 host suites in `CMakeLists.txt` (init_state,
  boot_media, storage, boot_slot, update_v3, update_policy, profiles, store_seed, security,
  session, …). The `security` seccomp half skips in sandboxed hosts — run it on QEMU/device.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| INIT-01 | High | open, confirmed | Device PID-1 launch validates `game_id` only for non-empty (`src/supervisor.c:2740`), then splices it into paths (`:2857,2886,2969,3010,3055`) with no `/`, `..` or length rejection. `valid_game_id()` exists only in the host session tool (`session/main.c:308,461`) — host validates, device does not. |
| INIT-02 | Medium | open, confirmed | Game stop path never escalates SIGTERM→SIGKILL (`supervisor.c:3135` TODO; `PLAYOS_GAME_EXIT_TIMEOUT_MS` at `init.h:38` is unused). A hung game can stall shutdown/handover. |
| INIT-03 | Medium | open, documented | Synchronous `ApplyUpdate` blocks the IPC worker; restart-policy and JSON-field helpers duplicated (CODE-REVIEW C2). |
| INIT-04 | Medium | parked | Live-USB boot, on-device 3-strike rollback and production-image gating checks still open (§Parked 15/17/12). |

## Completeness

All promised PID-1 capabilities are implemented (mount/pivot, `playos-data`, supervision,
updates, sandbox, installer mode, `playos-session`). No missing feature; open items are
hardening, worker-asynchrony and hardware evidence.

## Stale claims to refresh in [MODULES/init/](../MODULES/init/index.md)

- `supervisor.c` is ~3361 lines (page says ~2174); manifest buffer is at `:2862`.
- Host suites are ~19–20 (page says "12 suites").
- Page `last-verified` is 2026-12-24 and predates S135/S140 additions.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **init: PID-1 `game_id` validation parity** — reuse `valid_game_id()` on the device launch
  path, cover empty/`/`/`..`/over-length, host tests + QEMU check.
- **init: game-stop escalation and async update** — SIGTERM→SIGKILL timeout using
  `PLAYOS_GAME_EXIT_TIMEOUT_MS`, move `ApplyUpdate` work off the IPC worker, extract shared
  restart-policy/JSON helpers.
- **init: verification closure** — execute the seccomp suite on QEMU/device, refresh module
  page counts, close or re-park §Parked 15/17.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
