# playos-shell — issues

> **scope** issue register for the shell module: severity, evidence, status ·
> **last-verified** 2026-12-24 · **source of truth** [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) +
> `playos-shell/src/` (read) · **cost** ~1.4k tokens

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

Open issues are actionable; `fixed` rows stay for one pass with their closing note. Closing an
issue means a code change plus a host test where feasible (see "Closing an issue"). `Evidence`
cites paths/lines in the 2026-12-19 shell source or a `G-###` gotcha from
[`../../08-gotchas.md`](../../08-gotchas.md); severity follows the rubric, never vibes.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| SHELL-01 | Medium | 21 pure-helper suites exist, but screen drawing, evdev input, carousel math and the main loop are still largely untested | `CMakeLists.txt` (21 `add_test`), `src/` vs `tests/` | UI/state/pacing regressions still ship device-only | open |
| SHELL-02 | Medium | Screen transitions bypassed `shell_switch_screen`, so `previous_screen` and `prev_screen` drifted | S70: `main.c` `shell_switch_screen` owns the 0.7 s change window; `prev_screen` removed; direct writes only early startup defaults | back-nav/redraw window drift | fixed 2026-12-19 (S70) |
| SHELL-03 | Medium | Three JSON parsers with different whitespace/escape tolerance | S70: shared `json_util.c/.h` replaces event/boot/status/network/manifest/profile/settings readers; host-tested | valid manifest/Wi-Fi/event data dropped | fixed 2026-12-19 (S70) |
| SHELL-04 | Medium | Screen/controller state lived in file-scope `static struct g` and caches outside owned state | S70 moved home/library_view/users/gallery/about/time/input to `shell_screen_state`; S71 added network/system_view; Gallery GPU handles remain local resources by design | reset/profile switch and host tests | fixed 2026-12-19 (S70/S71) |
| SHELL-05 | Medium | Blocking mount/sysfs scan runs on the render thread during an action/screen open | `screen_settings.c:211-235,271`; `screen_installer.c:137,255-260`; `screen_system.c:150` | input stalls when scanning disks/payload | open |
| SHELL-06 | Low | Fallback gamepad fd leaked when a named/preferred pad was found later | S70: `find_gamepad_device` closes `best_fd` before returning the preferred fd | leaked fd per preferred-device switch | fixed 2026-12-19 (S70) |
| SHELL-07 | Low | Repo `AGENTS.md` labelled screens stubs / pointed at missing `launcher.c` / omitted the retired LVGL stack | `playos-shell/AGENTS.md` (refreshed 2026-12-19: OpenXMB, fonts, pacing, LVGL retired) | contributors read a stale map | fixed 2026-12-19 |
| SHELL-08 | Medium | OpenXMB chrome duplicated between login and home | S68: shared `xmb_ui`/`xmb_layout`/`xmb_tokens` (now `shell_tokens.h`) kit; Home/Library/Network/System use it | third/fourth copy for new screens | fixed 2026-12-19 (S68/S71) |
| SHELL-09 | Medium | `SCREEN_HOME` was a composite with Game Library view, legacy switch and placeholder table | S69: explicit `SCREEN_LIBRARY`, `home_model`/`library_model`/`cover_registry`, placeholder provider; S71 removed legacy switch | real library/store integration and host tests | fixed 2026-12-19 (S69/S71) |
| SHELL-10 | Low | Two overlapping design-token systems (OpenXMB design units vs classic fractions/quantizer) | S72: `shell_tokens.h` merges `XMB_*`/`UI_*` + semantic colours; `login_design.h`, `ui_tokens.h`, `xmb_tokens.h` removed | palette/metric drift between UI families | fixed 2026-12-19 (S72) |
| SHELL-11 | Low | Legacy Media Bar reachable through hidden mode inside `SCREEN_HOME` | S71: `SCREEN_NETWORK`/`SCREEN_SYSTEM`, `media_bar*` deleted, `home.legacy`/`screen_home_enter_legacy` removed | dual navigation/state semantics and extra redraw branches | fixed 2026-12-19 (S71) |
| SHELL-12 | Low | Shell `PERF` records always origin/role `shell/shell`; no screen/view attribution | S73: optional `scene` on shell PERF, single-scene window reset, devd/CLI scene fields + `shell-scenes` suite/baseline | frame budgets cannot be attributed to login/home/library | fixed 2026-12-19 (S73) |

## Dependency between issues

- SHELL-08 and SHELL-09 are the enabling pair for the next UI features (Game Library real
  data, Store, Media): extract `xmb_ui`/`xmb_layout` (SHELL-08) then split Home/Library and
  introduce a library model/provider (SHELL-09). `restructure.md` Phase 1–2 sequences this.
- SHELL-02 and SHELL-11 touch the same navigation surface; fix `shell_navigate` (SHELL-02)
  before promoting the legacy Media Bar to an explicit route (SHELL-11).
- SHELL-03 needs a small JSON helper with host tests; SHELL-01's harness already exists, so
  add the parser suite alongside it.
- SHELL-12 is independent and cheap (perf-only, dev images); verify with `test_perf_stats`.
- SHELL-05 and SHELL-06 are contained warm-ups; SHELL-07 is closed by the docs refresh.

## Closing an issue

1. Change the code.
2. Add or adjust the host test (pure-model suites live under `tests/`, registered in
   `CMakeLists.txt:240-348`; device-only paths record evidence in the sprint result).
3. Flip `Status` to `fixed` with the date and bump `last-verified` in the touched pages.
