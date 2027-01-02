# playos-shell — Phase 2 sprint write-ups

> **scope** detailed write-ups for the six Phase 2 (Wave 2) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P2-S1 implemented; P2-S2..S6 realigned after P2-S1) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~5.5k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan) and
[`maturity-phase1.md`](maturity-phase1.md). Every sprint below is a **placeholder write-up**:
not yet a `playos-spec/src/sprints/**` document and without a spec sprint number. Local IDs
(`P2-S<n>`, tasks `P2-S<n>-T<k>`) hold until scheduled.

Phase 2 goal: reduce duplication in screens and dispatch, bring UX feedback rules into one
system, and make the structure match the documented invariants. Phase 2 builds on P1's
deliverables: `shell_hold_confirm` + unified toasts (P1-S5), hint/footer removal (P1-S4),
`add_shell_test()`/CI workflow (P1-S6), docs truth (P1-S7), probes/fd hardening/theme helpers
(P1-S1..S3).

---

## P2-S1 — Shared UI building blocks

**Goal:** extract the repeated modal / progress / gauge / confirm UI into shared helpers so
screens stop copy-pasting the same math.

**Primary outcome:** one `ui_bar_draw()`/`ui_hold_gauge_draw()` pair in `ui_chrome` drives every
progress and hold bar, one `ui_modal_begin()` helper draws every confirm/modal backdrop+panel,
and `installer_confirm_start()` is the single installer-start path.

**Covers:** B4 · **Sequencing:** after P1-S5 (`shell_hold_confirm` model exists); P2-S5 splits
the affected functions later. **Status:** implemented 2027-01-01 (`playos-shell` `a3d7827`, pin
`playos-refdistro` `b3bc278`).

**Evidence (pre-fix):**
- Installer confirm path duplicated: `installer_confirm_start()` (`screen_installer.c:38-75`,
  no production caller today) and the hold-A completion block (`:132-181`) repeat the
  `prepare_install` / `start_installer_target` / error-card sequence. The standalone path also
  sets `install_stage_since` on error (`:55,61`), which the inline copy omits.
- Progress bars: `draw_progress_bar()` in `screen_system.c:524-538` (used `:642`; keeps a 0.04
  stub while percent is 0), installer install-progress bar (`screen_installer.c:236-250`), while
  hold gauges are drawn inline/separately via `shell_hold_confirm_progress()` (P1-S5):
  installer `:388-397`, recovery `screen_recovery.c:452-468`, System `draw_hold_bar`
  `screen_system.c:540-552` used `:649-652`, Users `users_draw_hold_bar` `:716-729` used
  `:1071,1264`, gallery `screen_gallery.c:786-806`.
- Modal boilerplate: `ui_glass_modal_backdrop` + `ui_glass_panel` (radius
  `h*UI_CARD_RADIUS_FRAC*1.8`) open-coded per modal: System `screen_system.c:623,632`
  (0.52×(0.30 update/0.24)), Recovery `screen_recovery.c:440-441` (0.60×0.42), Gallery
  `screen_gallery.c:764-765` (0.50×0.30), `:839-840` (0.52×0.64), `:905-906` (0.52×0.58), Users
  `users_draw_modal_box` `screen_users.c:1031-1045` (five callers `:1060,1077,1120,1171,1231`),
  Installer `screen_installer.c:357` (0.84×0.58 panel without backdrop). Gallery's OSK
  backdrop-only block (`:989`) and regular non-modal panels (about/game_detail/settings/storage/
  time/main) are out of scope.

**Decisions locked:**
1. **Pure geometry (layout_math).** Add `float layout_bar_fraction(float frac)` (clamp to
   0..1; non-positive/NaN → 0) and `void layout_modal_box(float w, float h, float wfrac,
   float hfrac, ui_rect *out)` (centered box) to `src/layout_math.[ch]`. Extend
   `tests/test_layout_math.c` (0/half/1/negative/overflow + modal sizes) — no new suite.
2. **Bar + gauge API (ui_chrome).** Add:
   - `struct ui_bar_colors { float br, bg, bb, ba; float fr, fg, fb, fa; };`
   - `void ui_bar_draw(float x, float y, float w, float h, float frac, float radius,
     const struct ui_bar_colors *c);` — track = `br/bg/bb/ba`, fill = `fr/fg/fb/fa * frac`
     (via `layout_bar_fraction`), radius 0 uses rectangles else rounded bars; no fill when
     frac ≤ 0.
   - `void ui_hold_gauge_draw(const struct shell_hold_confirm *hc, double now, float x,
     float y, float w, float h, float radius, const struct ui_bar_colors *c);` — computes
     `shell_hold_confirm_progress()` and calls `ui_bar_draw()`.
   Adopt `ui_bar_draw` in System update progress (preserve the 0.04 stub in the caller),
   installer install progress, and all five hold gauges; delete `draw_progress_bar`,
   `draw_hold_bar`, `users_draw_hold_bar` and the inline bar blocks. Keep each caller's current
   geometry/colours via `ui_bar_colors` (accent slot, danger, primary, bg alphas 0.10/0.30/0.35)
   so visuals do not drift.
3. **Modal helper (ui_chrome).** Add `void ui_modal_begin(struct playos_shell *s, float wfrac,
   float hfrac, ui_rect *out)`: computes the centered box with `layout_modal_box`, draws
   `ui_glass_modal_backdrop(w,h)` then focused `ui_glass_panel(..., h*UI_CARD_RADIUS_FRAC*1.8,
   true, 1.0f)`, and returns the box. Adopt in System (0.52×0.30/0.24), Recovery (0.60×0.42),
   Gallery confirm/albums/move (0.50×0.30, 0.52×0.64, 0.52×0.58), Users (replace all five
   `users_draw_modal_box` calls and delete the wrapper), and Installer (0.84×0.58; gains the
   missing backdrop and moves y from 0.20h to centered 0.21h — accepted one-time normalization,
   record in before/after screenshots). Keep the Gallery OSK backdrop-only call and non-modal
   panels as-is.
4. **Installer dedupe.** In the hold-fire branch (`screen_installer.c:132-181`), call
   `installer_confirm_start(s)` and return; delete the inlined sequence. The function already
   clears `installer_confirm`/resets `installer_hold`, logs, runs the trusted prepare/start flow
   (and settings fallback), and now also sets `install_stage_since` on error so
   `INSTALL_CARD_HOLD_OFF` protects the error card.
5. **Tests/verification.** Extend `tests/test_layout_math.c` (existing `add_shell_test()` target,
   35 suites remain); `ui_chrome` drawing stays untested by host tests (no GL).
   Before/after screenshots of: System update modal, Installer confirm + progress, Recovery
   confirm, Users power/delete, Gallery confirm/albums/move (session/device).

**Work packages (done):**
- **P2-S1-T1 Progress bar.** `layout_bar_fraction` + `ui_bar_draw`; adopt System/installer
  progress bars.
- **P2-S1-T2 Hold gauge.** `ui_hold_gauge_draw`; adopt installer/recovery/System/Users/gallery.
- **P2-S1-T3 Modal helper.** `layout_modal_box` + `ui_modal_begin`; adopt System/Recovery/
  Gallery/Users/Installer; keep OSK backdrop-only.
- **P2-S1-T4 Installer confirm dedupe.** Hold completion calls `installer_confirm_start()` and
  returns; delete the duplicated sequence.
- **P2-S1-T5 Tests.** Extend `test_layout_math.c` for bar clamp + modal box.

**Acceptance criteria:**
- [x] One bar-drawing path (`ui_bar_draw`) and one hold-gauge helper (`ui_hold_gauge_draw`);
      grep shows no local bar geometry in system/installer/recovery/users/gallery.
- [x] One modal backdrop+panel path (`ui_modal_begin`); no screen repeats the centered
      backdrop+panel geometry (non-modal panels and OSK backdrop-only excluded).
- [x] `installer_confirm_start()` is the only copy of the prepare/start/error sequence.
- [x] `test_layout_math` covers bar clamp/modal box; `ctest` 35/35, wiring green, zero warnings.

**Verification:** host tests for pure geometry; before/after screenshots per affected modal and
progress/confirm state (dev/session) — include the Installer backdrop/1% shift.

**Gotchas:** `ui_chrome.h` must include/forward `struct shell_hold_confirm`; do not fold
non-modal `ui_glass_panel` panels or Gallery OSK backdrop into `ui_modal_begin`; keep the
System progress 0.04 stub in the caller; `test_theme`/`test_settings` compile `screen_gallery.c`
with `--gc-sections` (new ui_chrome calls stay unreachable and get dropped — verify link);
`installer_confirm_start()` may switch screens in the no-trusted-IPC build, so call it and
return immediately; keep `installer_confirm_start` declared in `shell.h:730`.

**Risk:** drawing refactors can shift pixels — capture before/after screenshots per screen.

**Implementation (2027-01-01):** `playos-shell` `a3d7827`: `layout_math` adds
`layout_bar_fraction()`/`layout_modal_box()` (+ tests in `test_layout_math.c`); `ui_chrome` adds
`ui_bar_colors`, `ui_bar_draw()`, `ui_hold_gauge_draw()` and `ui_modal_begin()`; System
progress/hold bars, installer install/hold bars, recovery hold bar, Users power/delete bars and
Gallery confirm bar use the shared helpers; all System/Recovery/Gallery confirm+albums+move,
Users five modals and Installer confirm modal use `ui_modal_begin()` (Installer gains the
backdrop and centered y; Gallery OSK backdrop-only stays); Installer hold completion calls
`installer_confirm_start()` and returns, deleting the duplicated sequence (error cards now set
`install_stage_since`). Verification: clean build, `PLAYOS_WERROR=ON` build clean, `ctest` 35/35,
wiring OK (24), flag audit OK (34). Close-out: pin `b3bc278`. **Parked:** before/after
session/device screenshot comparison for the affected modals and bars.

---

## P2-S2 — Placeholder and copy sweep

**Goal:** remove stale placeholder behaviour and settle one "not available yet" presentation
and one display-clipping mechanism.

**Evidence:**
- Stale Settings toast: `screen_settings.c:487-488` `"Storage & saves tools are coming soon"`
  is the unreachable else-branch after `idx == 7` opens `SCREEN_STORAGE` (`:482`) and `idx == 8`
  opens `SCREEN_SYSTEM` (`:484`) — dead copy for the 9-card hub.
- Placeholders: Media search `screen_media.c:470`, media tile `:494`, audio/HDR `:511`;
  Network `Cloud & Remote is coming soon` `screen_network_view.c:217`, Cloud Saves / Remote
  Play rows `:755-777`, service-card badges `:1061-1065`, tab cards `:1884-1893`; Profile
  editing `screen_profile.c:179`; Library sort `screen_library_view.c:615` (all now show via
  shared `shell_toast_push()` after P1-S5).
- Inconsistent truncation: `%.40s` (`screen_network.c:347,372,457,557,568`,
  `screen_network_view.c:436`), `%.48s` (`screen_network_view.c:650,1042`), `%.100s`
  (`:1435-1448`), `%.60s` (`screen_gallery.c:534,767,777`),
  `%.20s`/`%.42s`/`%.17s` (`screen_settings.c:195,1617,1803`),
  `%.64s`/`%.127s` (`screen_account.c:147,774`, `screen_account_register.c:166-211`) — display
  truncation baked into `snprintf` widths while `_clipped` renderers also exist.

**Work packages:**
- **P2-S2-T1 Stale Settings branch.** Remove the unreachable storage toast branch (or map the
  index to `SCREEN_STORAGE`); keep the hub index mapping and `settings_hub_model` tests aligned.
- **P2-S2-T2 One placeholder pattern.** Define one presentation for parked surfaces (single
  wording + action feedback, delivered through P1-S5 `shell_toast_push()` / shared
  `ui_chrome` helpers where visual), apply to Media/Network/Profile/Library, and keep the
  `docs/stitch-screen-contract.md` gap register in sync. Implement cheap wins or label honestly.
- **P2-S2-T3 Clipping unification.** Display clipping is done by the `_clipped` renderer;
  `snprintf` widths cover full field capacity (buffer safety) only. Fix the audited sites and
  any similar ones found by a `rg "%\.[0-9]+s"` sweep.
- **P2-S2-T4 Tests.** Extend pure model tests affected by the Settings mapping (via
  `add_shell_test()`); no behavioural drift elsewhere.

**Acceptance criteria:**
- [ ] No "coming soon" copy remains for an already-implemented feature (Settings Storage branch
      gone).
- [ ] Remaining placeholder surfaces share one wording/pattern and are listed in the Stitch gap
      register.
- [ ] Audited display strings are clipped by `_clipped` helpers; no `%.Ns` used for display
      truncation; buffers hold full field widths.
- [ ] `ctest` 35/35, wiring green, zero warnings.

---

## P2-S3 — Motion and visual-accessibility pass

**Goal:** honour `reduce_motion` on every animated screen and record a contrast/focus review.

**Evidence:**
- `reduce_motion` is read only by `screen_home.c` (`:214,404,418,430,463,477,562`),
  `screen_settings.c:700,2182`, `screen_media.c:435,459`, `screen_users.c:480,1269` (plus
  `settings.c` persistence and `main.c:2067` background-phase gate).
- Animated screens that never read it: store family (`screen_store*.c`),
  `screen_network_view.c`, `screen_gallery.c`, `screen_account.c`,
  `screen_account_register.c`, `screen_trophies.c`, `screen_leaderboard.c`,
  `screen_system_view.c`, `screen_storage.c`, `screen_time.c`, `screen_about.c`,
  `screen_developer.c`, `screen_installer.c`, `screen_recovery.c`, `screen_splash.c`,
  `screen_game_detail.c`, `screen_library_view.c`.
- Per-screen easing/pulsing/scrolling/fades exist independently (e.g. scroll interpolation,
  focus scale, splash hold+fade, progress spinners). P2-S1's shared `ui_bar_draw()`/
  `ui_hold_gauge_draw()`/`ui_modal_begin()` (`ui_chrome.c:136-181`) are immediate (no
  animation): hold/progress bars report functional state and must stay visible under
  reduce-motion, while callers' easing/pulse/fade animations respect the flag.

**Work packages:**
- **P2-S3-T1 Animation inventory.** Enumerate every animation per screen with `file:line`
  (easing, pulse, scroll, fade, spinner, splash; exclude immediate P2-S1 bar/modal drawing)
  and record the intended reduce-motion state.
- **P2-S3-T2 Shared motion policy.** Add `shell_motion_enabled(s)` and a factored
  `motion_lerp(s, current, target, k)` (instant when disabled); adopt across all screens from
  the inventory.
- **P2-S3-T3 Splash/overlays.** Decide and implement reduce-motion behaviour for
  `screen_splash` (instant/short) and any spinners.
- **P2-S3-T4 Contrast/focus review.** Review palette×accent matrix (including high-contrast and
  OLED) after P1-S3; note findings and fix obvious issues (focus ring vs background, dim text).
- **P2-S3-T5 Tests.** Host test for the motion helper (`add_shell_test()`); screenshot
  evidence for representative screens with reduce-motion on/off.

**Acceptance criteria:**
- [ ] Every animated screen has a documented reduce-motion behaviour and honours the flag
      (inventory complete, grep-audited).
- [ ] With reduce-motion enabled, static content renders identically frame to frame except data
      updates.
- [ ] Motion helper unit-tested.
- [ ] Contrast review across palette×accent recorded, with any fixes; no regressions.
- [ ] `ctest` 35/35, wiring green, zero warnings.

---

## P2-S4 — Screen registry and dispatch table

**Goal:** replace the ~8 parallel dispatch lists in `main.c` with one screen descriptor table so
adding a screen touches one place.

**Evidence:**
- Eight parallel lists in `main.c` (current after P1): scene names `:77-106`;
  `shell_switch_screen` enter switch `:1092-1117` (function `:1082-1118`); update dispatch
  `:1999-2024`; draw dispatch `:2091-2116`; `hud_owns` chain `:2120-2152`; busy predicates
  `:2034-2063` (P1-S5 added gallery confirm); `topbar_section_for_screen` `:998-1008`;
  debug-route `strcmp` chain `:1203-1394`.
- `tools/check-screen-wiring.sh` (registered as CMake test at `CMakeLists.txt:553`) is the only
  guard and greps enum/function presence; wiring 24 enum screens currently.
- Adding a screen (e.g. SCREEN_STORAGE in S140) requires edits in all these lists.

**Work packages:**
- **P2-S4-T1 Descriptor table.** Define `struct shell_screen_desc` (`id`, `name`, `scene`,
  debug aliases, `enter`/`update`/`draw`, `hud_owns`, `busy`, `topbar_section`) and a single
  `k_shell_screens[]` table (new `src/shell_screens.c` or in `main.c`).
- **P2-S4-T2 Lookup-based dispatch.** Replace every switch/if-chain with lookups:
  `shell_screen_desc(id)`, name/debug-alias lookup, and table-driven calls for
  enter/update/draw/hud_owns/busy.
- **P2-S4-T3 Wiring guard update.** Update `check-screen-wiring.sh` to validate the table
  (every enum row exists, unique names/aliases, handlers/reset present) and keep it a ctest.
- **P2-S4-T4 Tests.** Add a host test for the pure descriptor metadata
  (id/name/scene/aliases/topbar completeness/uniqueness, no raylib) via `add_shell_test()`, in
  addition to the script check for handler/reset completeness.

**Acceptance criteria:**
- [ ] One table row per enum screen; adding a screen is one table edit plus its module; the
      wiring guard catches omissions.
- [ ] No per-screen switch/if-chain remains for scene/enter/update/draw/debug/hud_owns/busy.
- [ ] Behaviour identical: all debug routes resolve; `screen_wiring` and all host suites pass.
- [ ] `ctest` 35/35, zero warnings.

**Risk:** behaviour drift from mechanical dispatch changes — do it in one change set with the
wiring guard updated in lock-step and a debug-screen smoke pass.

---

## P2-S5 — State ownership and `main.c` decomposition

**Goal:** restore the "one mutable state struct" invariant where practical and split the
oversized `main()` and update/draw functions.

**Evidence:**
- `main.c` file-scope mutable globals: audio sounds/state `:128-132`; capture thumbnail
  `:136-137`; `g_game_foreground`/`g_audio_next_retry` `:144-145`;
  `g_audio_defaults_applied` `:219`; `g_audio_boot_delta` `:250`. (Signal-handler state
  `g_shell` `:115`, `g_screenshot_request` `:118` and `g_exit_signal` `:122` from P1-S2 is
  justified.)
- `settings.c:43-50` eight module globals (`g_dir`, `g_sys_path`, `g_profiles_root`,
  `g_profile_id`, `g_profile_dir`, `g_profile_path`, `g_dirty`, `g_next_flush`) — a second
  global store outside `struct playos_shell`.
- `main()` spans `main.c:1399-2286` (~888 lines).
- Oversized functions: `screen_settings_update` `screen_settings.c:430-765` (~335 lines),
  `screen_network_view_draw` `:1671-1895` (~224), `screen_gallery_update` `:416-625` (~209),
  `screen_users_update` `:493-665` (~172), `network_draw_download_row` `:1371-1521` (~151).

**Work packages:**
- **P2-S5-T1 `main.c` globals → state.** Move sounds, audio foreground/retry state and the
  capture thumbnail into `struct playos_shell`; keep `g_shell`/`g_screenshot_request` as the
  documented signal-handler exceptions and update the AGENTS invariant note.
- **P2-S5-T2 `settings.c` state.** Move the settings store into a context owned by the shell
  (or a `struct shell_settings_ctx *` parameter), or document and bound the exception; keep the
  public `settings_*` surface stable for tests and preserve P1-S2's canonical profile-id
  validation on the moved state.
- **P2-S5-T3 Split `main()`.** Extract `shell_init(argc, argv)`, `shell_loop(s)` and event
  handlers (input/trusted/screenshot/status) without changing loop order or behaviour.
- **P2-S5-T4 Split large functions.** Break the named update/draw functions into static
  sub-functions by section (navigation, actions, draw blocks). P2-S1 already removed modal/bar
  draw blocks from System/Installer/Recovery/Users/Gallery; split the remaining bodies (current
  ranges above: `screen_gallery_update`/`screen_users_update` unchanged).
- **P2-S5-T5 Tests.** Update `test_shell_state`/`test_shell_paths` if signatures move (new
  suites via `add_shell_test()`); add no behaviour change.

**Acceptance criteria:**
- [ ] Only signal-handler state remains as mutable file-scope globals in `main.c`, documented;
      or the invariant text matches reality.
- [ ] `main()` is under ~200 lines; the five named functions are split into named helpers.
- [ ] All 35 host suites and wiring pass; debug-screen smoke shows no behavioural change.
- [ ] Zero warnings.

**Risk:** broad mechanical refactor — land in small commits (globals first, then `main` split,
then function splits) with tests/session smoke between each.

---

## P2-S6 — Design-unit tokenization and flag hygiene

**Goal:** replace recurring inline design-unit numbers with named tokens, drop the duplicate
token, route logging through the API and tighten compiler flags where feasible.

**Evidence:**
- 1036 inline `* u` occurrences in `src/*.c` (`grep -o '\*[[:space:]]*u\b'`); highest
  counts: `screen_network_view.c` (176), `screen_account.c` (82), `screen_library_view.c` (72),
  `screen_profile.c` (66), `screen_trophies.c` (61), `screen_store_sources.c` (55),
  `screen_store_detail.c` (50), `screen_leaderboard.c` (50), `screen_store.c` (49),
  `screen_account_register.c` (44), `screen_store_downloads.c` (38), `screen_media.c` (37).
- `xmb_ui.c:241-390` topbar hardcodes sizes/gaps/radii (`42.0f*u`, `16.0f*u`, `34.0f*u`,
  `24.0f*u`, `30.0f*u`, `20.0f*u`, `6.0f*u`, `8.0f*u`).
- Duplicate token: `UI_FOCUS_SCALE` and `UI_FOCUS_SCALE_MOTION` both `1.05f`
  (`shell_tokens.h:122-123`).
- Non-API logging: `downloads.c:583-588` `dl_store_log` calls `fprintf(stderr, …)`.
- P2-S1's shared helpers (`ui_chrome.c:136-181`) centralize modal radius
  (`UI_CARD_RADIUS_FRAC * 1.8f`) and bar track/fill alphas (0.10/0.30/0.35); these constants
  and the new `ui_chrome` metrics are tokenization candidates now that they occur once.
- Compile flags: `-Wall -Wextra -Wno-unused-parameter` (`CMakeLists.txt:339`; `PLAYOS_WERROR`/
  `PLAYOS_SANITIZE` exist since P1-S6); hardcoded pixel bits remain in `render_util.c:255,310`
  (2 px AA margin) and `layout_math.c:17` (24 px HUD floor).

**Work packages:**
- **P2-S6-T1 Tokens for recurring metrics.** Add named tokens in `shell_tokens.h` for common
  pill heights, icon sizes, gaps, radii and the topbar cluster; migrate `xmb_ui.c` topbar first
  (and the P2-S1 `ui_chrome.c` modal radius/bar alpha constants), then per-screen passes in
  waves; record before/after inline counts.
- **P2-S6-T2 Duplicate token.** Remove or alias `UI_FOCUS_SCALE_MOTION`.
- **P2-S6-T3 Logging.** Replace `dl_store_log`'s `fprintf` with the shared logging API
  (`PLAYOS_LOG_*`); sweep shell sources for other direct `stderr` logging.
- **P2-S6-T4 Flags / pixel constants.** Try removing `-Wno-unused-parameter` (fix or document),
  and convert the 2 px AA margin and 24 px HUD floor to tokens/fractions where sensible.
- **P2-S6-T5 Tests.** Token/theme tests where values are asserted; pure helper tests for any
  extracted geometry (registered through `add_shell_test()`).

**Acceptance criteria:**
- [ ] `xmb_ui.c` topbar uses tokens for all sizes/gaps; inline `* u` count reduced measurably
      and the per-screen pass recorded.
- [ ] Duplicate focus-scale token resolved.
- [ ] No direct `fprintf`/`stderr` logging outside the logging API in shell sources (audited).
- [ ] Compile-flag decision recorded; build remains zero warnings.
- [ ] `ctest` 35/35, wiring green.
