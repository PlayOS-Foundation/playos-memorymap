# playos-runtime — dev quality

> **scope** a read-only quality assessment of `playos-runtime`, mapped to [CODE-REVIEW.md](../../CODE-REVIEW.md) grades · **last-verified** 2026-12-24 (profile-client test noted; grades from the 2026-11-12 review) · **source of truth** the review + `playos-runtime` source · **cost** ~1k tokens

Read this before you touch the repo, and before you decide *what to fix first*. It is the
"is this code any good" answer for the runtime module; the actionable register lives in
[issues.md](issues.md).

## Grades

From [CODE-REVIEW.md](../../CODE-REVIEW.md) — `C` means "acceptable with known debt":

| Dimension | Grade | One line |
|---|---|---|
| Structure | B | tight connect/send/recv/close; one file, one job |
| Readability | B | well-commented, Doxygen'd header, sprint-tagged sections |
| Errors | C | two `*Error` replies return success |
| Resources | C | one leaked message per shell event |
| Conventions | C | `-Wno-unused-parameter` hides dead params |
| Tests | D | 749-line client has zero coverage |
| Docs | C | `AGENTS.md` says "protocol-only" (false) |
| **Overall** | **C** | readable, confidently wrong in two places |

## Strengths

- **Centralised exchange** — `send_and_recv()` (`src/trusted_control.c:43`) and `send_only()`
  (`:113`) are the only two paths that open a socket; every request funnels through one of them,
  and the free happens before the close.
- **Good XML documentation** — `protocols/playos-v1.xml` annotates `since="2"` on the OSK
  requests/events, so versioning is discoverable from the source.
- **Nameable errors** — error paths `fprintf` the server's detail string, not just a code.
- **Bounds-checked where it matters** — `launch_game` (`:227-228`), `set_perf_profile`
  (`:460-463`) and `apply_update` (`:602-604`) check their `snprintf` return value.
- **Static, PUBLIC surface** — `libplayos-trusted` with `PUBLIC` includes
  (`CMakeLists.txt:16-25`) cannot leak into games by accident.

## Weaknesses (ranked)

1. **Leak on the live loop** — `shell_poll_json` returns `1` at `:748` without
   `playos_ipc_message_free()`, while every parse heap-allocates (`ipc_framing.c:320,347`).
   Runs during installs/updates. *CODE-REVIEW C5.*
2. **Error replies treated as success** — `send_and_recv` rejects only three types (`:76-92`);
   `ConnectNetworkError` and `StartInstallerError` return `0`. *C4.*
3. **No JSON escaping** — raw `%s` splices across eight `snprintf` calls corrupt the frame on a
   quote or backslash. *C3.*
4. **Unchecked `snprintf`** — six call sites skip the truncation check and silently emit
   malformed JSON. *C3.*
5. **Dead `fd` + dead connect/disconnect** — nearly every function ignores its `fd` (`:221`);
   `playos_trusted_connect`/`disconnect` (`:135`, `:141`) are unused, hidden by
   `-Wno-unused-parameter` (`CMakeLists.txt:33`). *C1.*
6. **Near-zero client coverage** — `trusted-control` links the vendored *server*; the S21
   `profile-client` test links `trusted_control.c` but exercises only the six profile wrappers.
   The shell listener, update/install/network calls remain untested. *C7.*

## Patterns

- **Connect-per-operation** — every call but the shell listener opens a fresh socket; the `fd`
  argument is vestigial.
- **Two poll functions, one rule** — `shell_poll` frees; `shell_poll_json` does not. Copy-paste
  that has already diverged in the same file.
- **Hand-built JSON** — no builder helper; the same escape-and-check bug repeats at eight sites.
- **String constants duplicated** — event literals in `trusted_control.h:40-52` plus hardcoded
  `"ApplyUpdate"` (`:609`) / `"ApplyUpdateError"` (`:87`).

## Honest note

The repo's own `AGENTS.md:3` still calls it "Protocol-only … contains no C implementation code".
It builds `libplayos-trusted` from a 749-line client and ships a 308-line header. The code wins
over the header comment (see [index.md](index.md) "Traps and known gaps").
