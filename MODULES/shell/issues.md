# playos-shell — issues

> **scope** issue register for the shell module: severity, evidence, status ·
> **last-verified** 2026-11-12 · **source of truth** [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) +
> `playos-shell/src/` (read) · **cost** ~1k tokens

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

All issues below are `open` — none is fixed today; closing one means a code change plus a host test
(see "Closing an issue"). `Evidence` cites `path:line` in shell source or a `G-###` gotcha from
`../../08-gotchas.md`; severity follows the rubric above, never vibes.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| SHELL-01 | Medium | 11.8k lines with zero tests and no seams, so parse/state logic can regress silently | `CMakeLists.txt`; dead host-test accessors `gamepad_db.c:69-71` | every change ships unverified | open |
| SHELL-02 | Medium | Screen transitions bypass `shell_switch_screen`, so `previous_screen` and `prev_screen` drift | `screen_settings.c:585-586,626-627`; `screen_home.c:43-47`; `shell.h:53,117` | back-nav and damage-driven redraw disagree after a transition | open |
| SHELL-03 | Medium | Three JSON parsers with three tolerance levels; two reject valid JSON with a space before `:` | `main.c:45-71`; `screen_network.c:91-121`; `screen_library.c:34-107` | a valid manifest makes a game vanish / a Wi-Fi scan is dropped | open |
| SHELL-04 | Low | File-scope mutable state scattered outside the one `struct playos_shell` | `screen_network.c:51-79,183-186`; `input.c:120-121`; `main.c:82-92` | second gamepad / re-entrant scan exposes stale state | open |
| SHELL-05 | Medium | Blocking mount + sysfs scan runs inside `_enter` on the render thread | `screen_settings.c:351-399,424`; `screen_installer.c:132-202` | input stalls on a slow device at screen open | open |
| SHELL-06 | Low | Fallback gamepad fd leaked when a named pad is found | `input.c:221-227` | one leaked fd per boot | open |
| SHELL-07 | Low | Repo `AGENTS.md` labels screens "(stub)", points at non-existent `launcher.c`, omits the LVGL stack | `playos-shell/AGENTS.md:35-39,115` | contributors follow a map that no longer exists | open |

## Dependency between issues

SHELL-01 must land before SHELL-03 and SHELL-04 are worth fixing — without host tests there is no
way to prove the parser and state changes are correct, so those two stay `open` until the harness
exists. SHELL-02 is independent and should be fixed before the next navigation feature lands.

SHELL-05 and SHELL-06 are safe warm-ups: small, contained, verifiable by boot inspection alone.
SHELL-07 is pure documentation and can be corrected in any touching commit.

## Closing an issue

1. Change the code.
2. Add or adjust the host test (SHELL-01 creates the harness first).
3. Flip `Status` to `fixed` and bump `last-verified`.
