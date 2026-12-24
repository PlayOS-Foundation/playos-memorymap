# playos-platform-api — issues

> **scope** open defect ledger for `playos-platform-api`: severity, evidence, impact, status ·
> **last-verified** 2026-12-24 (API-01/02/03 re-checked: still open; test inventory now 6 suites) · **source of truth** `playos-platform-api/src/`,
> `playos-platform-api/include/` and the review in [`CODE-REVIEW.md`](../../CODE-REVIEW.md) ·
> **cost** ~1.5k tokens

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

No Critical here: the one path-escape-adjacent finding (API-06) is defense-in-depth only — the
primary validation lives in init's `valid_game_id()`.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| API-01 | High | Two touch prototypes declared outside `extern "C"` → C++ ABI break | `include/playos/playos_input.h:35-45` (before `extern "C"` at `:47`) | any C++ consumer fails to link against the frozen version-1 ABI | open |
| API-02 | High | `playos_storage_atomic_write` does no `fsync`, yet the header claims "safe against crashes" | `src/playos_storage.c:147-171` vs `include/playos/playos_storage.h:71-72` | save-game data loss on power loss, contradicting the documented guarantee | open |
| API-03 | Medium | No `-Wall -Wextra`; `CONTRIBUTING.md:33` claims `-Werror` runs in CI | `CMakeLists.txt`, `CONTRIBUTING.md:33` (CODE-REVIEW C1 ✅) | "zero warnings" cannot be false because none are produced | open |
| API-04 | Medium | IPC reply accepted by substring `"accepted":true`; no magic/length validation | `src/playos_power.c:275-336` | a truncated/garbled frame reads as success (false positive to caller) | open |
| API-05 | Medium | Post-resume audio gate: `is_foreground` == last == `FOREGROUND`, resume sends only `RESUME` | `src/playos_lifecycle.c:118-120`, `src/playos_audio.c:304,344`; `playos-init/src/shutdown.c:139-167` | volume/mute setters stay gated after resume — verify intended semantics against spec before coding | open |
| API-06 | Medium | `PLAYOS_GAME_ID` spliced into paths with no `/`/`..` rejection | `src/playos_storage.c:91-100` (CODE-REVIEW C3 ⚠) | defense-in-depth layer missing; init's validation is the only barrier | open |
| API-07 | Low | Touch drain loop unbounded | `src/backends/backend_evdev.c:920-931` | a burst of touch events spins the read loop past the gamepad drain cap | open |
| API-08 | Low | `monotonic_ms()`/`read_int_file()` duplicated across two units | `src/playos_power.c:40-45,51-62`; `src/playos_display.c:25-43` | copy-paste divergence risk on the same helpers | open |
| API-09 | Low | Bare `extern int playos_lifecycle_is_foreground(void)` with no internal header | `src/playos_audio.c:30` | declaration drifts from definition with no compiler check | open |
| API-10 | Low | Negative discovery cached permanently (backlight, touch) | `src/playos_display.c:80-83`, `src/backends/backend_evdev.c:851-855` | a device appearing after first poll is never found until restart | open |
| API-11 | Low | Backend header comment claims reserved buttons "stripped" there (they are not) | `src/backends/backend_evdev.c:36-41` vs `backend_evdev.h:19` | reader trusts the comment over the code in the security-sensitive strip path | open |

## Dependency between issues

- Land **API-03** (warning flags) first — it changes the compile contract every other fix is
  verified under.
- **API-01** is an independent one-liner; can land in parallel.
- **API-05** is blocked on confirming lifecycle semantics against `playos-spec/src/platform-api.md`
  before any code change.
- **API-06** follows the init `valid_game_id()` fix (`playos-init`) — it is the second layer, not
  the first.
- **API-11** (comment) is a prerequisite for anyone touching `backend_evdev.c`.

## Closing an issue

Change the code; add/adjust the host test (`ctest` — `test_power`, `test_gamepad_db`,
`test_desktop_shim`, `test_storage`, `test_storage_profile`, `test_storage_env`); flip `Status`
to `fixed` and bump `last-verified` to the verification date.
