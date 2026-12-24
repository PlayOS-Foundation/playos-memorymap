# playos-runtime — issues

> **scope** the open/routed defect register for `playos-runtime`, with the severity rubric and the procedure for closing an entry · **last-verified** 2026-12-24 · **source of truth** `playos-runtime` source + [CODE-REVIEW.md](../../CODE-REVIEW.md) · **cost** ~1k tokens

Every entry names a defect in `src/trusted_control.c` (or its docs/build). RT-01/02/03/04/06/07
remain open (re-checked 2026-12-24); RT-03's `json_escape_str` helper now covers the profile
wrappers only, and RT-05 is partially addressed by the S21 `profile-client` test (client linked,
profile wrappers only). Severity follows the workspace rubric.

## Severity rubric

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

## Issue register

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| RT-01 | High | `shell_poll_json` leaks 2 heap allocations per event (missing `playos_ipc_message_free`) | `src/trusted_control.c:748` cf `:212` | unbounded growth in the shell's install/update loop | open |
| RT-02 | High | `ConnectNetworkError` / `StartInstallerError` replies return 0 (success) | `src/trusted_control.c:76-92,326,437`; contract `trusted_control.h:130-132`; symptom [G-020](../../08-gotchas.md) | a failed install/connect is reported as accepted | open |
| RT-03 | Medium | 8 raw-`%s` JSON splice sites, no escaping (game_id, ssid/psk/security, target_disk/payload_device, path, step_name, reason) | `src/trusted_control.c:224-226,315-317,420,423-424,602,643,693-695,713-714` | a quote or backslash corrupts the frame | open |
| RT-04 | Medium | 6 unchecked `snprintf` calls skip the truncation check | `src/trusted_control.c:315,420,423,643,693,713` | silent truncation → malformed JSON | open |
| RT-05 | Medium | Client test coverage is only the S21 profile wrappers (`profile-client` links `trusted_control.c`); the shell listener, update/install/network calls are untested (`trusted-control` links only the vendored server) | `CMakeLists.txt:61-92` | regressions in the trusted client ship unnoticed | open (partial) |
| RT-06 | Low | dead `fd` parameter + unused connect/disconnect, masked by `-Wno-unused-parameter`; `CONTRIBUTING.md:33` claims `-Werror` in CI | `src/trusted_control.c:221`, `trusted_control.h:93,105,116`, `CMakeLists.txt:33`, `CONTRIBUTING.md:33` | misleading surface; dead code hides real defects | open |
| RT-07 | Low | `AGENTS.md` declares "protocol-only / no C implementation" | `playos-runtime/AGENTS.md:3` | readers trust the wrong state | routed |

## Dependency between issues

- **RT-03 and RT-04 share one root cause** — hand-built JSON with no escape-and-check helper.
  Fix both with a single builder; do not patch the eight sites independently.
- **RT-05 should land with or after RT-01 and RT-02** — a client test that exercises the fixed
  paths is the only way to keep them fixed.
- **RT-06 is a prerequisite for touching anything cleanly** — dropping `-Wno-unused-parameter`
  and removing the dead `fd`/connect/disconnect surface makes the compiler report the class of
  defect that currently ships.

## Closing an issue

1. Change the code in `playos-runtime` (and `protocols/playos-v1.xml` if the entry touches it).
2. Add or adjust a host test in `tests/test_trusted_control.c` (link `trusted_control.c`, not only the vendored server).
3. Flip the `Status` cell to `fixed`/`wontfix`, bump `last-verified` above, and run `ctest --test-dir build --output-on-failure`.
