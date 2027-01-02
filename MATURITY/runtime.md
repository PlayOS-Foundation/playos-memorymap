# runtime — maturity review (protocol + trusted client, verify, store)

> **scope** maturity and completeness review of `playos-runtime` (canonical Wayland XML,
> `libplayos-trusted`, `libplayos-verify`, shared store/profile clients) ·
> **last-verified** 2027-01-02 · **source of truth** [`MODULES/runtime/`](../MODULES/runtime/index.md)
> pages, [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-runtime/src/` · **cost** ~0.8k tokens

**Verdict: correct on the wire, weak client robustness (grade C).** The protocol mirror,
GPK1/catalog verification, store cache and trust boundary are sound and tested; two confirmed
client defects (leak, error-reply-as-success) and JSON-escaping debt remain.

## Shipped / evidence

- Canonical `protocols/playos-v1.xml` (mirrors checked by `sync-playos-protocol.sh`).
- `libplayos-trusted` (`trusted_control.c`, ~1461 lines) — control/compositor client frames;
  `libplayos-store` (S102/ADR-0023 shared store); `libplayos-verify` (S24 GPK1/catalog/
  entitlements); profile/BT/dev/eject/hardware-policy clients.
- 8 test files: `test_trusted_control`, `test_profile_client`, `test_bt_client`,
  `test_dev_client`, `test_eject_removable_client`, `test_hwpolicy_client`, `test_store`,
  `test_verify` (module page still says "2 tests").

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| RT-01 | High | open, confirmed | `playos_trusted_shell_poll_json` (`trusted_control.c:1249-1276`) returns `1` at `:1275` without freeing the heap-allocated `msg`; leaks per successful poll in the shell loop during installs. |
| RT-02 | High | open, confirmed | Error reply rejection covers only `Error`, `LaunchGameError`, literal `ApplyUpdateError` (`trusted_control.c:96,101,107`); init sends `PLAYOS_IPC_TYPE_START_INSTALLER_ERROR` (`playos-init/src/ipc_handler.c:1361`), so `start_installer_target()` reports success on failure. Connect-network failure relay type not re-verified end to end. |
| RT-03 | Medium | open, documented | `game_id`/`ssid`/`psk`/`path`/`target_disk` spliced into JSON with raw `%s` at six sites — quote/backslash corrupts frames (CODE-REVIEW C3). |
| RT-04 | Medium | open, documented | JSON builder truncation/escaping debt (no shared builder/limits check). |

## Completeness

Feature surface is complete for trusted control, verification and the shared store; no missing
protocol/API capability. Gaps are robustness/leak fixes and test coverage of error paths.

## Stale claims to refresh in [MODULES/runtime/](../MODULES/runtime/index.md)

- `trusted_control.c` is ~1461 lines (page says ~749).
- Test count is 8 files (page says 2 tests); page `last-verified` 2026-12-24.
- RT-07 (header naming) is resolved.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **runtime: client hardening** — fix the `shell_poll_json` leak; reject every `*Error`
  reply type centrally (incl. `StartInstallerError`) with unit tests per operation.
- **runtime: JSON builder** — one escaping/truncation helper for all wire JSON splice sites,
  with fuzz/limit tests; refresh the module page counts.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
