# playos-shell — dev quality

> **scope** quality assessment of the shell module: grades, strengths, weaknesses, patterns ·
> **last-verified** 2026-11-12 · **source of truth** [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) +
> `playos-shell/src/` (read) · **cost** ~1.5k tokens

Grades mirror the shell row of `CODE-REVIEW.md` (§Scorecard). They are judgement; the evidence is
what matters. ✅ = re-read in source, ⚠ = reviewer judgement not independently confirmed.

## Grades

| Dim | Grade | Justification |
|---|---|---|
| A Structure/layering | **B** | Clean per-screen split + shared seams (`render_util.c`, `gamepad_db.c`, `screencopy.c`, `shell_lvgl.c`); but file-scope mutable state is scattered and some transitions bypass `shell_switch_screen`. |
| B Readability | **B** | Well-commented (hardware quirks at the line they bite); but long draw functions with dense inline centering math. |
| C Errors/robustness | **B−** | Real defensive work — bounded screencopy, fork+pipe network scan, hold-to-confirm; undermined by hand-rolled JSON and blocking mount/sysfs in `_enter`. |
| D Resource mgmt | **C** | One fd leak on the startup path; icon/shader/font state in file-scope arrays reloaded, not managed. |
| E Consistency | **C** | Many globals violate the one-struct rule; `-Wno-unused-parameter`; three JSON parsers; two "previous screen" fields. |
| F Testability | **D** | Zero tests, no `enable_testing()`, no seams; most logic `static` and evdev/Wayland-coupled. |
| G Docs | **B** | Excellent inline hardware-quirk comments; but the repo `AGENTS.md` is stale (see Honest note). |

## Strengths

- Hardware quirks documented at the line they bite: `/EFI` is not the boot disk
  (`screen_installer.c:93-100`), the one-byte-too-many `boot.json` fix (`screen_recovery.c:221-226`),
  the single-connection IPC deadlock (`screen_game_detail.c:48-52`). ⚠
- Bounded screencopy: a 2000-frame guard cap (`screencopy.c:448-452`) and every Wayland listener slot
  filled (`screencopy.c:296-315`) — the two failure modes that crash naive screencopy clients. ⚠
- Allocation-free child in the network scan: fork + pipe with `_exit(0)` in the child
  (`screen_network.c:188-245`), so a `malloc` in the child cannot corrupt the parent. ⚠
- Central rendering seam: `render_util.c` is the only file that touches raylib draw calls; the pure
  `net_*` accessors (`screen_network.c:735-832`) are shared by the raylib and LVGL screens. ⚠
- Destructive action is hold-to-confirm (3 s A-hold to erase a disk, `screen_installer.c:298-304`)
  and input-gated during transitions (`:267-273`, `screen_game_detail.c:39-40`). ⚠

## Weaknesses (ranked)

1. **Zero tests, no seams** — no `enable_testing()`/`add_test` in `CMakeLists.txt`;
   `gamepad_db.c:69-71` declares host-test accessors (`playos_db_line_count`, `playos_db_line`) that
   nothing calls. Cost: every change is verified on-device or not at all. ✅
2. **Transitions bypass `shell_switch_screen`** — `screen_settings.c:585-586,626-627`,
   `screen_home.c:43-47`, `screen_game_detail.c:82-83`, `screen_installer.c:292-293,374-376,244-245`.
   Cost: `previous_screen` (`shell.h:53`) and `prev_screen` (`shell.h:117`) drift apart, so back-nav
   and damage-driven redraw disagree. ✅
3. **File-scope mutable state** — the network panel is a `static struct g` in
   `screen_network.c:51-79` plus scan globals `:183-186`; `g_db_remap`/`g_db_from` in `input.c:120-121`;
   audio globals in `main.c:82-92`. Cost: violates the one-global-state rule; state is non-obvious. ✅
4. **Three JSON parsers** — `main.c:45-71`, `screen_network.c:91-121`, `screen_library.c:34-107`; two
   reject valid JSON with a space before `:`. Cost: a valid manifest can make a game vanish from the
   library. ✅ (`CODE-REVIEW` C2)
5. **Blocking syscalls on screen open** — `screen_settings.c:351-399` iterates `/sys/class/block` and
   `mount()`s read-only from `screen_settings_enter` (`:424`); `screen_installer.c:132-202`
   `installer_scan_disks`. Cost: input stalls for the duration; a slow device drops frames. ⚠
6. **Startup fd leak** — `input.c:221-222` returns the named-pad fd without closing the fallback
   `best_fd` opened at `:227`. Cost: one leaked fd per boot; low, but on a live path. ⚠

## Patterns

- The `screen_NAME_enter/update/draw` trio is applied consistently — it only breaks on navigation
  *semantics*, where `_enter` does the heavy I/O and `_update` mutates state.
- `render_*` wrappers centralise drawing, but the abstraction stops at rendering: screens call JSON,
  sysfs and IPC directly.
- Dense inline layout math: `(w - render_text_width(t,s))*0.5f` appears ~20× in `screen_installer.c`.
- `static` function-local state used as UI memory (`screen_settings.c:1003-1006`,
  `input.c:967-968,1068-1069`) — survives screen changes only by accident.

## Honest note

`playos-shell/AGENTS.md` is the single most misleading thing. It labels most screens "(stub)", points
launch at a non-existent `launcher.c` (`:115`), uses `WAYLAND_DISPLAY=wayland-1` (`:109`), and omits
`screencopy.c`, `gamepad_db.c`, `shell_lvgl.c`, `theme.c` and all six `lv_screen_*.c`. It never
mentions that there are **two parallel UI stacks** (default raylib + runtime-gated LVGL at
`/data/config/lvgl-shell`).
