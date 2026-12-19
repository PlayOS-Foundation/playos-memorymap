# playos-shell — restructuring proposal

> **module** `playos-shell` · **scope** proposed target architecture and phased refactor
> based on the 2026-12-19 tree · **last-verified** 2026-12-19 · **source of truth**
> `playos-shell/src/` (read) + [`architecture.md`](architecture.md) ·
> **cost** ~2.2k tokens

> **progress (2026-12-19):** Phases 1–5 are implemented in Sprints 68–73: shared `xmb_ui`/
> `xmb_layout` + `shell_tokens.h`, explicit `SCREEN_LIBRARY`/`SCREEN_NETWORK`/`SCREEN_SYSTEM`,
> owned `shell_screen_state`, `json_util`, shell `PERF` `scene` attribution + baseline, and
> legacy Media Bar files deleted. Residual polish (System modal typography, stale comments,
> warnings) is `playos-spec/src/sprints/Sprint-74.md`. The narrative below is the original
> pre-S68 proposal and is kept for rationale; `index.md`/`architecture.md` are current.

## Why restructure now

The shell's centre of gravity moved from the classic Media Bar to the OpenXMB (PS5) visual
system, and new Stitch screens (Game Library landed as a view; Media and Store are next) are
the growth path. The current tree shows the strain:

- 21.2k lines in 33 C files; `screen_users.c` (~2.0k) and `screen_home.c` (~1.8k) are the two
  largest files and hold the two halves of one visual language.
- Shared OpenXMB chrome is copy-pasted between login and home (glow ellipse/texture, wave
  ribbons, backdrop, footer badge/label layout, hints) rather than owned by a UI kit.
- `SCREEN_HOME` hides three products behind booleans (`g.view` home/library, `g.legacy`
  Media Bar) and the Game Library renders a static `k_home_lib[]` placeholder table.
- The classic screens use a different token/metric system (`ui_tokens.h` fractions +
  `ui_chrome.c`) than OpenXMB (`login_design.h` 1280×720 design units), and both include each
  other's headers.
- 11 host test suites cover pure models/helpers well (`update_flow`, `hud_model`,
  `library_view`, `perf_stats`, `layout_math`, …), but screens, input, carousel math and the
  loop are untested; state lives in file-scope `g` structs that tests cannot reset.
- Dev Companion performance work (`playos-dev profile/bench/monitor`) already reads shell
  `PERF` records, but every frame is tagged `shell/shell` with no scene attribution.

Doing this before adding Media/Store prevents a third and fourth copy of the OpenXMB chrome
and keeps the 60 fps / low-idle-battery loop easy to preserve.

## Target shape

Keep the event loop, Raylib backend and trusted-IPC boundary; reorganise the UI layer:

```
src/
  main.c                 composition root + event loop (pacing, trusted/lifecycle, PERF)
  shell.h                lifecycle + owned state structs + screen interfaces
  ui/
    render_util.c        sole Raylib draw boundary (fonts, wrappers, fallbacks)
    tokens/              xmb_tokens.h (palette + design units) / ui_tokens.h (classic fractions, until converged)
    xmb_ui.c/.h          Backdrop, waves, glow, glass pill, brackets, cards, footer/hints (render helpers)
    xmb_layout.c/.h      Pure geometry: footer width, card pitch, clamp/step, hit/focus math
    ui_chrome.c, layout_math.c, shell_hud.c   classic/shared chrome + HUD
  screens/
    users/               users_view.c + users_model.c (profiles, OSK, manage/delete/power)
    home/                home_view.c + home_model.c (recent list, hero metadata, subcards)
    library/             library_view.c (UI) + library_model.c (installed/recent/store provider, filters)
    settings/, gallery/, network/, time/, about/, detail/, recovery/, installer/
  assets/
    icon_registry.c, cover_registry.c   asset lookup/refcount; no per-screen texture globals
  models/                pure helpers: update_flow, hud_model, library_view, gallery_scan,
                         perf_stats, layout_math, timezone, settings store
```

Patterns to adopt:

1. **One OpenXMB UI kit + pure layout.** Move the verbatim helpers from `screen_home.c` and
   `screen_users.c` into `ui/xmb_ui.c`; put width/pitch/easing/clamp math in `xmb_layout.c`
   with host tests. Fold `login_design.h` into `xmb_tokens.h` as the single OpenXMB palette
   and design-unit contract; keep a mapping for classic screens instead of mixing both in
   one file.
2. **Screen = explicit route, model + view.** Make Game Library a real screen (or explicit
   route) instead of `g.view`; make the legacy Media Bar an explicit route instead of
   `g.legacy`; `SCREEN_HOME` becomes just Home. One `shell_navigate()` helper updates both
   `previous_screen`/`prev_screen` and runs `_enter`; remove direct `current_screen =`
   assignments (closes SHELL-02).
3. **Data providers, not static tables.** Define a small `library_source` provider for
   installed (real `/data/games` + manifest), recent (playtime), and future store/demo data;
   `screen_library.c`'s loader becomes the installed provider; `home_model` derives recent
   rows/filters. Move `k_home_lib[]` out of the view; covers go through
   `cover_registry.c` with explicit load/unload per profile. This is the enabler for the real
   Game Library and PlayOS Store screens.
4. **Owned state, reset-able.** Embed screen controller structs in `struct playos_shell`
   (e.g. `struct users_state users; struct home_state home;`) or pass an owned context; drop
   new file-scope `g` structs. Pure reducers per model let host tests drive state changes
   without Raylib/evdev.
5. **Converge the classic UI.** After Home/Media/Store move to OpenXMB, migrate
   Network/System/Power out of the legacy Media Bar, delete `media_bar*.c`/background/theme
   duplication, and restyle the remaining classic screens with the shared chrome (or keep
   `ui_chrome.c` as the classic kit). Retire obsolete tokens/comments (`render_util.c` header
   still describes the retired bitmap font).
6. **Dev Companion observability.** Add an optional scene tag to shell `PERF` records
   (`home`, `library`, `users`, …) under the Sprint 62 format contract so
   `playos-dev profile/bench` can attribute frame time per screen; keep the record
   backwards-compatible and covered by `test_perf_stats`. This makes future tuning measurable.

## Phases (incremental, each shippable)

| Phase | Sprint | Change | Exit signal |
|---|---|---|---|
| 1 | `playos-spec/src/sprints/Sprint-68.md` | Extract `ui/xmb_ui.c` + `xmb_layout.c` from home/users; unify OpenXMB tokens under `xmb_tokens.h`; add host tests for pure layout/footer math | No visual diff on Ally screenshots (`users`, `home`, `library`); ctest adds XMB layout suite |
| 2 | `playos-spec/src/sprints/Sprint-69.md` | Split `SCREEN_HOME`: explicit `SCREEN_LIBRARY`, `home_model`/`library_model`, cover registry; move `k_home_lib` behind a placeholder provider | Home/Library navigation, filters and cover rendering match today; model tests cover recent/filter/selection |
| 3 | `playos-spec/src/sprints/Sprint-70.md` | Navigation + parsing + state hygiene: one `shell_navigate`, merge `previous_screen`, remove direct assignments; shared JSON parser with tests; close fallback fd; embed `g` states in shell state | SHELL-02/03/04/06 closed; host tests for parser/state transitions |
| 4 | `playos-spec/src/sprints/Sprint-71.md`, `playos-spec/src/sprints/Sprint-72.md` | UI convergence: move Network/System/Power into OpenXMB, retire legacy Media Bar and `g.legacy`, then unify tokens/chrome/background across classic screens (Recovery/Installer stay GL-safe) | `media_bar.c`/background deleted, theme/background moved to shared helpers; no duplicated XMB helpers or tokens |
| 5 | `playos-spec/src/sprints/Sprint-73.md` | Per-scene PERF tags + device baselines for login/home/library; update playos-dev baseline docs/tests | `playos-dev profile` distinguishes scenes; 60 fps active / 1 fps idle budgets per scene |

Each phase keeps the current invariants: controller-only A/B semantics, audio handoff,
trusted IPC single-connection rule, opt-in 60 Hz pacing and event-driven idle `poll()`.

## Trade-offs and guardrails

- **Recommended: incremental extraction (Phase 1–2 first).** Low visual risk, immediate
  de-duplication before Media/Store screens, and the placeholder library becomes a tested
  model/provider interface without changing the compositor or platform API.
- **Alternative rejected — big-bang component/widget framework.** A retained-mode or
  generic widget tree would rewrite every screen and put the verified 60 fps/1 fps pacing
  and drawing fallbacks at risk for little user-visible gain.
- **Alternative rejected — reintroduce LVGL/web views.** ADR-0006/0014 keep Raylib as the
  only UI stack and LVGL only in the overlay OSK; a second toolkit would double the surface
  area and break the current backend.
- **Risks:** visual regressions (mitigate by moving draw helpers verbatim and comparing
  Ally screenshots); state reset mistakes on profile switch (tests for model reset); scope
  creep in Phase 4 (retire legacy only after Network/System/Power parity on device). No
  changes to wire protocols, `libplayos` ABI, or the raylib backend are required.

## What not to do

- Do not add another 2k-line `screen_*.c` by pasting `screen_home.c`/`screen_users.c`
  helpers; extract the kit first.
- Do not put more fields in `struct playos_shell` without a model/ownership decision.
- Do not add a second `current_screen` assignment path or a third JSON parser.
- Do not remove the frame-callback timeout fallback or stack `SetTargetFPS(60)` on top of
  `platform_playos_set_frame_pacing()` — both protect the verified pacing/idle behaviour.

## Read next

[`architecture.md`](architecture.md) · [`issues.md`](issues.md) · [`devquality.md`](devquality.md) ·
[`../tools/index.md`](../tools/index.md) · [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md)
