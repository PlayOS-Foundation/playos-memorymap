# platform-api — maturity review (libplayos public ABI)

> **scope** maturity and completeness review of `playos-platform-api` (the only C ABI games may
> use) · **last-verified** 2027-01-02 · **source of truth**
> [`MODULES/platform-api/`](../MODULES/platform-api/index.md) pages,
> [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-platform-api/{include,src,tests}/` · **cost** ~0.9k tokens

**Verdict: largest shipped public surface (grade C+).** `libplayos` 0.13.0 (minor 13, ABI v1)
covers system, lifecycle, input (controller/touch/OSK), display, storage (incl. removable),
audio, power/thermal quality, logging, account, device, cloud (incl. saves) and store. Two
ABI/durability defects and missing build warning flags are the maturity blockers.

## Shipped / evidence

- 13 public headers (12 module headers + `playos.h`): `playos.h`, `playos_system/lifecycle/input/display/storage/audio/power/
  logging/account/device/cloud/store.h`; recent additions present — cloud saves
  (`playos_cloud_save_*`, S127), rumble (S124), quality recommendation (S125), store icon path
  (S121), removable path (S140).
- 13 test files (power, gamepad_db, account, cloud, cloud_saves, device, input, storage,
  storage_env, storage_profile, storage_removable, store, desktop_shim); evdev/stub backends.
- `playos-platform-api/AGENTS.md` is current; the memory-map module page was refreshed 2027-01-02.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| API-01 | High | open, confirmed | `playos_input_touch_supported` (`include/playos/playos_input.h:35`) and `playos_input_get_touch_state` (`:45`) are declared before `extern "C" {` (`:47-49`); C++ consumers get mangled symbols and link failures. |
| API-02 | High | open, confirmed | `playos_storage_atomic_write` (`src/playos_storage.c:262-280`) writes temp + `rename` with no `fsync`; the "safe against crashes" contract is overstated. |
| API-03 | Medium | open, confirmed | `CMakeLists.txt` sets no `-Wall -Wextra` (CODE-REVIEW C1) — the module shipping the frozen ABI compiles silent. |
| API-04 | Medium | open, confirmed | `reply_is_accepted` (`src/playos_power.c:304-306`) matches substring `"accepted":true` without frame/magic/length validation. |

## Completeness

No missing promised API — everything in the platform-api contract is implemented (cloud saves,
store, account, removable storage, haptics, quality recommendations); the page's old "remaining
stubs" note is obsolete. Gaps are ABI/durability defects, warning flags, and broader IPC reply
parsing robustness.

## Page refresh (2027-01-02)

- [MODULES/platform-api/](../MODULES/platform-api/index.md) refreshed: version 0.13.0, 13 headers (12 module + `playos.h`), 13 test binaries, `last-verified` 2027-01-02. Workspace root `AGENTS.md` still cites libplayos 0.12.0/minor 12 (outside this map).

## Proposed polish sprints (placeholders — no sprint doc yet)

- **platform-api: ABI and build hygiene** — move touch prototypes inside `extern "C"`, add
  `-Wall -Wextra` and fix fallout, add a C++ header/compile smoke test.
- **platform-api: storage durability** — `fsync` temp file + directory (or correct the contract
  and docs), add crash-consistency test.
- **platform-api: IPC reply parsing** — frame validation (magic/length) instead of substring
  matching; tests for truncated/coalesced replies; refresh module page counts/version.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
