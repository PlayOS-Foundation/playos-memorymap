# playos-shell — Phase 2 sprint write-ups

> **scope** detailed write-ups for the six Phase 2 (Wave 2) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P2-S1..P2-S5 implemented; P2-S6 implementation-ready) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~9.5k tokens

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

**Evidence (pre-fix, review tree):**
- Installer duplicated the confirm path (`screen_installer.c:38-75,132-181`); progress/hold
  bars were drawn inline in System/Installer/Recovery/Users/Gallery (`screen_system.c:524-552`,
  `screen_installer.c:236-250,388-397`, `screen_recovery.c:452-468`,
  `screen_users.c:716-729`, `screen_gallery.c:786-806`); modal backdrop+panel geometry repeated
  across System/Recovery/Gallery/Users/Installer (`screen_system.c:623,632`,
  `screen_recovery.c:440-441`, `screen_gallery.c:764-765,839-840,905-906`,
  `screen_users.c:1031-1045`, `screen_installer.c:357`).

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

**Primary outcome:** the dead Settings storage toast branch is gone; every parked surface uses
one `Not available yet` label/toast helper; display clipping is done by the `_clipped` renderers
only, with full field-width buffers and a documented allowlist for field-capacity copies.

**Covers:** B5, B7 · **Sequencing:** independent; after P1-S5 (`shell_toast_push`), P2-S1
(`ui_chrome` helpers) and P2-S6 (token names) where touched. **Status:** implemented
2027-01-02 (`playos-shell` `2036817`, pin `playos-refdistro` `9e813e4`).

**Evidence (pre-fix, review tree):**
- Settings hub had an unreachable `else` toast (`screen_settings.c:486-489`) behind the real
  Storage/System cards.
- Parked surfaces with "coming soon"/placeholder copy: Media (`screen_media.c:470,493-496,511`),
  Network (`screen_network_view.c:212,217,755-780,1061-1066,1884-1893`), Profile
  (`screen_profile.c:179`), Library sort rows (`screen_library_view.c:306-332,615`).
- Display `snprintf` `%.Ns` truncations across network messages/view, settings summary/BT toast,
  gallery prompts, account unlink title, store sources, main update toast and
  `cloud_player_label`; legitimate capacity/JSON `%.Ns` allowlist stayed in `settings.c`,
  `store_backend.c`, `shell_probes.c`, account/register/trophies/settings-address,
  `cloud_seen.c`, `screen_leaderboard.c:345`; Stitch gap register
  (`docs/stitch-screen-contract.md:153-166`) still said "placeholder tabs".

**Decisions locked:**
1. **Settings branch.** Delete the unreachable `else` branch/toast (`screen_settings.c:486-489`);
   keep `settings_area_tab` (0-5) and the `idx 6/7/8` screen switches; no `settings_hub_model`
   API change (existing grid/scroll tests stay green).
2. **One unavailable presentation.** In `ui_chrome.h/.c` add
   `#define UI_UNAVAILABLE_LABEL "Not available yet"` and
   `void ui_unavailable_toast(struct playos_shell *s, const char *feature);` which pushes
   `"<feature> is not available yet"` via `shell_toast_push()` for 2.5 s. Replace every parked
   surface with it:
   - Media: `"Media search"`, the tile label (`k_tiles[].label`), `"Audio & HDR configuration"`;
   - Network: toasts `"Remote Play"` / `"Cloud & Remote"`; spotlight tag
     `"Not available yet  •  Cloud Saves"` / `"Not available yet  •  Remote Play"`, button and
     status value `UI_UNAVAILABLE_LABEL`, Remote Play `values[2]` = `UI_UNAVAILABLE_LABEL`,
     Remote desc `"Remote streaming will connect to paired hosts in a future update."`;
     service-card badges `UI_UNAVAILABLE_LABEL` (subtitle keeps detail e.g. "Not configured" /
     `UI_UNAVAILABLE_LABEL`); tab cards badge/status `UI_UNAVAILABLE_LABEL`;
   - Profile: `"Profile editing"`;
   - Library: NORTH → `ui_unavailable_toast(s, "Library sorting")`; replace the two fake sort
     rows (`:306-332`) with one static `"Title (A-Z)"` row (matches `sort_games()`) and a muted
     `UI_UNAVAILABLE_LABEL` line; update the stale "placeholder" code comments (`:238,260,306`).
   Update the Stitch gap register wording (Cloud & Remote/Media/Profile/Library sort) to match.
3. **Display clipping rule.** No `%.Ns` on display strings: use full `%s` into buffers sized for
   the full field plus prefix/suffix and let the `_clipped` renderer
   (`render_draw_text_clipped`/`_bold_clipped`/`render_draw_text_face_clipped`) clip at draw
   time. Concretely:
   - `screen_network.c`: drop `%.40s`/`%.32s` (messages `n->message[96]` fit full SSID; logs
     full strings).
   - `screen_network_view.c`: drop `%.40s`/`%.48s`/`%.100s`; enlarge the service-card
     `subtitle` buffer to 160 (`:1005`/`:1042`); switch the passphrase title (`:652`) and
     download row title (`:1452`) to `_clipped` (full `w-2*pad` / `left_w`).
   - `screen_settings.c`: drop `%.42s` (hub summary is clipped at `:985`) and `%.20s`
     (toast is clipped in main); keep `:1803` as an address-width capacity copy.
   - `screen_gallery.c`: drop `%.60s` (album/name max 63; buffers fit; prompts already clipped).
   - `screen_account.c`: drop both `%.64s`, switch confirm title draw (`:777`) to `_clipped`
     (`w - 2*pad`).
   - `screen_store_sources.c`: widen `shell_store_sources_state.message` 128→160 and use
     `"Refreshing %s"`; remove `keypref` (`%.12s...`), format `"key %s"` with full
     `public_key[128]` and draw clipped; widen draw `line[512]`→`[1024]`, format full
     `"ID: %s   Name: %s   URL: %s"` and keep the clipped render.
   - `main.c:1963`: use `"Update failed: %s"` (error[128] fits toast[192]).
   - `cloud_models.c:384`: use `"%s"` (player[96] capacity bound).
   The allowlist in Evidence is the only acceptable residual `%.Ns` after the sweep.
4. **Tests/verification.** Keep `test_settings_hub` green; extend `tests/test_cloud_models.c`
   with a long display-name capacity check; add no new suites (35 total). `rg` audit:
   `coming soon|Coming soon|placeholder|%\.\d+s` must show only the allowlisted sites; link
   check on `docs/stitch-screen-contract.md`. Session/device screenshots of Media, Network
   (Overview/Cloud), Profile, Library sidebar and Store Sources add modal.

**Required repositories:** `playos-shell` (code, tests, `docs/stitch-screen-contract.md`);
`playos-memorymap` (status); `playos-refdistro` (pin).

**Work packages (done):**
- **P2-S2-T1 Stale Settings branch.** Delete the unreachable else/toast; leave mapping and tests
  unchanged.
- **P2-S2-T2 One unavailable pattern.** `UI_UNAVAILABLE_LABEL` + `ui_unavailable_toast()`;
  migrate Media/Network/Profile/Library; remove fake sort rows; sync gap register.
- **P2-S2-T3 Clipping unification.** Apply the full-field buffers + `_clipped` render changes
  listed in decision 3; keep only allowlisted `%.Ns`.
- **P2-S2-T4 Tests.** Keep `test_settings_hub`; extend `test_cloud_models`; run `rg` audit,
  wiring guard, `ctest` 35/35, zero warnings.

**Acceptance criteria:**
- [x] Settings storage toast branch removed; hub cards 0-8 still map (tabs 0-5, Network 6,
      Storage 7, System 8); `settings_hub` tests pass.
- [x] All parked surfaces use `UI_UNAVAILABLE_LABEL` / `ui_unavailable_toast()` wording; no
      "coming soon" or "placeholder" user-facing copy remains; Library sort rows no longer
      imply selectable options; gap register matches.
- [x] No display string built with `%.Ns`; audited texts use full `%s` + sized buffers and
      `_clipped` renderers where they can overflow; only the Evidence allowlist retains `%.Ns`.
- [x] `test_cloud_models` covers long-name capacity; `ctest` 35/35, wiring green, zero warnings.

**Gotchas:** `ui_unavailable_toast` lives in `ui_chrome.c` (already includes `shell.h`; only
forward-declare `struct playos_shell` in the header); keep `library_search`/filter working
(they are implemented; only the sort rows are fake); network `d->tag`/`badge` widths are narrow
— verify `Not available yet` fits after the change (clipped renderers if needed); store-sources
state struct layout changes `message[160]` (reset is memset; no serialization); `_clipped`
variants exist for body/bold/face (`shell.h:820-846`); `test_theme`/`test_settings` compile
`screen_gallery.c` with `--gc-sections` and must still link; do not "fix" the allowlisted
capacity copies/JSON/`%.0s`.

**Implementation (2027-01-02):** `playos-shell` `2036817`: `ui_chrome` adds
`UI_UNAVAILABLE_LABEL` + `ui_unavailable_toast()`; dead Settings storage toast removed; Media,
Network (spotlight/cards/badges/tab cards/toasts), Profile and Library (static Title A-Z row + Not available yet line) switched to the shared wording; display `%.Ns` replaced with full
buffers + `_clipped` renderers across network messages/view (160-byte service subtitle,
clipped passphrase/download titles), settings summary/BT toast, gallery prompts, account unlink
title, store sources (message[160], full key line + clipped, full add summary line[1024]),
main update toast (`%.127s` capacity copy) and `cloud_player_label`; stitch gap register and
AGENTS copy synced; `test_cloud_models` asserts a 60-char display name is preserved.
Verification: clean build, `PLAYOS_WERROR=ON` build clean, `ctest` 35/35, wiring OK (24), flag
audit OK (34), `rg` copy audit clean, truncation audit shows only the allowlist. Close-out: pin
`9e813e4`. **Parked:** session/device screenshots of Media, Network, Profile, Library sidebar
and Store Sources.

---

## P2-S3 — Motion and visual-accessibility pass

**Goal:** honour `reduce_motion` on every animated screen and record a contrast/focus review.

**Covers:** B6 · **Sequencing:** after P1-S3 (single effective accent) and P2-S1/P2-S2
(shared immediate UI helpers); independent of P2-S4..S6. **Status:** implemented 2027-01-02
(`playos-shell` `1efc668`, pin `playos-refdistro` `8a06367`).

**Evidence (re-verified 2027-01-02):**
- Local easing existed only in Home (`screen_home.c:462-481,560-568`), Media
  (`screen_media.c:456-464`) and Users (`screen_users.c:474-490`), all gated by
  `reduce_motion`; shared backdrop waves use `bg_anim_time`, advanced only while busy and
  `!reduce_motion` (`main.c:2066-2070`). All other screens have no local continuous animation
  (functional busy flags, recovery scroll repeat, immediate P2-S1 bars; `shell_transition.c`
  is unwired from S81/82).
- The one ungated animation was the splash: 1.80 s hold + 0.55 s fade (`screen_splash.c:24-25,
  63-84`) and `shell_effects_draw_splash()` 3 ribbons/34 particles driven by `elapsed_time`
  (`shell_effects.c:144-200`, phase `:161`).

**Decisions locked:**
1. **Motion API.** Add `src/motion.[ch]` with
   `float shell_motion_ease(float current, float target, float dt, float tau, bool enabled)`
   — `current + (target - current) * (1 - expf(-dt / tau))`, returning `target` when
   `!enabled`, `tau <= 0`, `dt <= 0`, or a non-finite input; only `<math.h>` + `<stdbool.h>`.
   Add `static inline bool shell_motion_enabled(const struct playos_shell *s)` (`s &&
   !s->reduce_motion`) after `struct playos_shell` in `include/shell.h`; header-only, so
   `motion.c`/pure tests never include `shell.h`.
2. **Adopt at the three eased sites (behaviour identical).** Replace the inline `expf` blocks
   with `shell_motion_ease(...)` using tau `0.09` (Home tile/scroll, Media tile) and `0.085`
   (Users pos), passing `shell_motion_enabled(s)`. Route the existing gates in
   `screen_home.c`, `screen_media.c`, `screen_users.c` (busy helpers included) through
   `shell_motion_enabled(s)`. Home title fade stays a clamped linear alpha but reads the
   helper; busy/ready helpers keep returning true when motion is disabled. Do not add motion
   to screens with no easing.
3. **Splash under reduce-motion = skipped.** `screen_splash_enter()` resets state and returns
   with `active=false` when `!shell_motion_enabled(s)` (settings load at `main.c:1437` before
   splash enter at `main.c:1549`; recovery/debug overrides already bypass splash). Update/
   busy/alpha are unchanged for normal mode. Freeze `shell_effects_draw_splash()` phase
   (`t = 0`) when motion is disabled as a defensive guard.
4. **Contrast/focus review = recorded, regression-tested, no palette changes.** WCAG 2.1
   ratios from the P1-S3 effective-accent matrix:
   - XMB `on_surf`/`bg_deep`: 13.7–21.0:1; `on_surf_var`/`bg_deep`: 8.7–13.8:1 and
     `/surf_cont`: 7.9–13.0:1; `outline`/`surf_cont`: 6.1–14.0:1; focus/`bg_deep`: 16.1–21.0:1
     and `/surf_cont`: 12.9–20.1:1.
   - Fixed accents vs `bg_deep` / `surf_cont`: blue 6.4–7.4 / 5.2–7.1, teal 8.0–9.2 / 6.4–8.8,
     amber 9.5–10.9 / 7.6–10.4, violet 5.5–6.3 / 4.4–6.1 (lowest violet on blue surface,
     4.4:1, ≥3:1 non-text/focus); high-contrast lift keeps all ≥10.0:1.
   - Classic `text`/`bg`: 12.0–21.0:1; `dim`/`bg`: 4.5–10.5:1 (midnight 4.54:1);
     `accent`/`focus` vs `bg`: 6.8–15.2 / 12.9–21.0:1.
   - `XMB_OUTLINE_VAR`/`surf_cont` 1.4–1.6:1 (3.7:1 high-contrast) is a decorative subtle
     divider, not text or a control boundary — accepted and recorded in the sprint result.
   Add `contrast_ratio()` + threshold assertions in `tests/test_theme.c` (on_surf ≥ 7:1 vs bg,
   on_surf_var ≥ 4.5:1 vs surface, outline ≥ 3:1, focus ≥ 3:1; classic text/dim ≥ 4.5:1).
5. **Tests.** New `tests/test_motion.c` via `add_shell_test(motion ...)` (enabled/disabled/
   zero-dt/negative-tau/convergence): `ctest` becomes 36/36 and `check-test-flags.sh` 35
   executable targets; extend `test_theme.c` for the contrast matrix; update counted
   references (`AGENTS.md`, module page, phase references).

**Work packages (done):**
- **P2-S3-T1 Inventory closure.** Confirm the inventory above with a grep audit
   (`reduce_motion` readers, `expf|sinf|cosf` in `screen_*.c`, `bg_anim_time` gate) and record
   the splash/busy behaviour table in the sprint result.
- **P2-S3-T2 Motion helper.** Add `src/motion.[ch]` and `shell_motion_enabled()` in
  `shell.h`; adopt at Home/Media/Users (`screen_home.c:462-481,560-568,400-437`,
  `screen_media.c:434-464`, `screen_users.c:474-490,1265-1273`).
- **P2-S3-T3 Splash policy.** Skip the splash when reduce-motion is on
  (`screen_splash.c:82-89`); freeze the splash-effects phase (`shell_effects.c:161`).
- **P2-S3-T4 Contrast/focus review.** Record the matrix and findings above; add the
  `test_theme.c` threshold assertions; make no palette/accent changes.
- **P2-S3-T5 Tests/docs.** `tests/test_motion.c`; `test_theme.c` contrast checks; update
  counts in `playos-shell/AGENTS.md` and memory-map test references.

**Acceptance criteria:**
- [x] Inventory grep-audited: only Home/Media/Users ease locally, shared backdrop frozen by
      `main.c:2067`, splash skipped under reduce-motion, `shell_effects_draw_splash` frozen.
- [x] With reduce-motion enabled, Home/Media/Users jump to targets immediately and no screen
      animates; with it off, easing durations match the pre-change values (0.09/0.085 tau).
- [x] `shell_motion_ease` unit-tested (enabled/disabled/edge cases); contrast thresholds
      asserted for all palettes × accents.
- [x] `ctest` 36/36, wiring green (24), `check-test-flags` OK (35), zero warnings.

**Verification:** host tests for `motion` and `theme`; grep audit of `reduce_motion` coverage;
session/device screenshots of Home, Media, Users and Splash with reduce-motion on/off
(parked if no display is available).

**Gotchas:** `motion.c` must stay raylib-free (host test links only it); `shell.h` already
includes `<stdbool.h>`; do not change `screen_splash_update`/`busy` timing for normal mode;
`settings_load()` must remain before `screen_splash_enter()`; the Users `users_anim_tick`
0.0015 snap threshold stays; keep `screen_*_busy()` returning false under reduce-motion so
the main loop can sleep at idle; `test_theme` compiles `shell_theme.c` in the `theme` target
(no new sources); drawing code stays untested by host tests.

**Risk:** low — only the three gated easing expressions and the splash entry/effect phase
change; normal-motion behaviour must remain bit-identical in timing.

**Required repositories:** `playos-shell` (code, tests, `AGENTS.md`), `playos-refdistro`
(version pin on close-out), `playos-memorymap` (status/result).

**Implementation (2027-01-02):** `playos-shell` `1efc668`: `src/motion.[ch]` adds
`shell_motion_ease()` and `include/shell.h` adds `shell_motion_enabled()`; Home/Media/Users
ease through the helper (tau 0.09/0.085) and gate busy/ready via it; `screen_splash_enter()`
skips the splash under reduce-motion and `shell_effects_draw_splash()` freezes its phase;
`tests/test_motion.c` (new `motion` suite) covers enabled/disabled/zero-dt/NaN/negative-tau/
convergence; `test_theme.c` asserts the WCAG contrast thresholds across all palettes × accents
(on_surf ≥7:1 vs bg, on_surf_var ≥4.5:1 vs surface, outline/focus ≥3:1, classic text/dim
≥4.5:1; `XMB_OUTLINE_VAR` decorative divider accepted); `playos-shell/AGENTS.md` and test
counts updated. Verification: clean build, `PLAYOS_WERROR=ON` build clean, `ctest` 36/36,
wiring OK (24), `check-test-flags` OK (35), grep audit shows no `expf` easing in screens and no
direct `reduce_motion` reads in Home/Media/Users. Close-out: pin `8a06367`. **Parked:**
session/device screenshots of Home, Media, Users and Splash with reduce-motion on/off.

---

## P2-S4 — Screen registry and dispatch table

**Goal:** one descriptor registry (`src/shell_screens.[ch]` + `.def`) replaces `main.c`'s eight
per-screen lists; lookups drive dispatch; guard + metadata test.
**Status:** implemented 2027-01-02 (`playos-shell` `309937d`, pin `playos-refdistro` `fb798a4`).
**Sequencing:** after P2-S3; before P2-S5.

**Evidence (2027-01-02):**
- `main.c` lists: scene `:77-106`; topbar `:998-1008`; enter `:1082-1118` (`:1093-1116`);
  update `:1999-2024`; draw `:2091-2116`; `hud_owned` `:2120-2152` (16 screens, 8 NULL); busy
  `:2034-2063` (Trophies/Leaderboard/Home/Media/Users + `screen_settings_wants_full_rate`;
  global `shell_store_busy`/probes/update stay); debug chain `:1203-1394`.
- `enum playos_screen` (`include/shell.h:43-68`, 24 values, no sentinel); prototypes
  `shell.h:469-716`; `check-screen-wiring.sh` (CMake `:554`) guards wiring + reset hooks;
  24 screens.
- Debug override keeps stateful presets (`:1203-1394`): `downloads`, `store-detail`,
  `store-downloads` origin, `users/login`, `settings` + 6 tabs, `recovery`,
  `detail/game_detail`, `games_search`/`games_nomatch`, `installer_confirm`,
  `recovery_logs`/`recovery_confirm`.
- P2-S3 added `motion` module/suite + `shell_motion_enabled()`; dispatch unchanged; busy hooks
  stay reduce-motion-gated. New `screen_registry` suite → `ctest` 37/37, flags 36.

**Decisions locked:**
1. **Registry.** `src/shell_screens.def` is the single row list: `SHELL_SCREEN(id, "name",
   topbar, enter, update, draw, hud, busy)` + `SHELL_SCREEN_ALIAS("alias", SCREEN_X)`.
   `shell_screens.c` expands it to `k_shell_screens[]` (`struct shell_screen_desc { id, name,
   topbar_section, enter, update, draw, hud_owns, busy }`) and `k_shell_screen_aliases[]`; the
   test expands `.def` metadata-only. Add `SCREEN_COUNT` sentinel to the enum (lookup bound;
   guard excludes it).
2. **Fields.** `name` = canonical PERF scene + debug name (all scene strings are debug names); `topbar_section` (Media 1, Network 2, Profile 3, Settings 4, System -1, else 0);
   `hud_owns` 16 screens (`main.c:2120-2152`), NULL for Game Detail/About/Time/Gallery/
   Recovery/Installer/Users/Storage; `busy` Home/Media/Users/Trophies/Leaderboard/Settings
   (`screen_settings_wants_full_rate`), else NULL; `shell_store_busy`/probes/update/
   `screen_splash_busy` stay global.
3. **API/dispatch.** Add `shell_screen_desc(id)` (bounds-checked),
   `shell_screen_lookup_debug(name)` (canonical + plain aliases), `shell_screen_scene(id)` (NULL
   unknown), `shell_screen_topbar_section(id)` (0 default),
   `shell_screen_enter/update/draw/hud_owns/busy(s)`; delete `shell_perf_scene()`/
   `topbar_section_for_screen()`. `shell_switch_screen()` keeps pre-enter writes then calls row
   `enter`; update/draw switch become lookups (splash/topbar/suspended guards, Users
   status-bar exception unchanged); busy/hud use row hooks. `shell_debug_screen_override()` runs
   presets first, then table lookup; unknown warns; debug comment updated.
4. **Guard/tests.** `check-screen-wiring.sh` parses `.def`: one row per enum, unique
   names/aliases, valid alias ids, handler prototypes+definitions, non-NULL hud/busy prototypes,
   reset hooks. New `tests/test_screen_registry.c`
   (`add_shell_test(screen_registry ...)`, `shell.h` + `.def`, no raylib): `count ==
   SCREEN_COUNT`, ids 0..n-1, unique names/aliases, alias/name disjoint, topbar in {-1,0..4}, hud/busy NULLs.

**Work packages (done):** T1-4 complete (registry, dispatch, guard, tests/counts).

**Implementation (2027-01-02):** `playos-shell` `309937d`, pin `playos-refdistro` `fb798a4`:
`src/shell_screens.def` has 24 `SHELL_SCREEN` rows + 10 plain aliases; `shell_screens.[ch]`
builds the descriptor/alias tables and lookup dispatch; `main.c` drops
`shell_perf_scene()`/`topbar_section_for_screen()` and the per-screen enter/update/draw/hud/busy
switches; stateful debug presets stay before lookup; `SCREEN_COUNT` added.
`check-screen-wiring.sh` validates `.def` rows/aliases/handlers/calls/resets;
`test_screen_registry` checks metadata. Verification: clean + `PLAYOS_WERROR=ON` build, `ctest`
37/37, wiring OK (24), flag audit OK (36), zero warnings. **Parked:** debug-screen smoke matrix.

**Gotchas:** keep switch state writes before enter; splash stays outside the table; keep
`shell_store_busy` global (per-screen wrappers differ); preset canonical names
(`users`/`settings`/`recovery`/`game_detail`/`store_detail`/`store_downloads`) precede lookup.

---

## P2-S5 — State ownership and `main.c` decomposition

**Goal/outcome:** one mutable state struct where practical; `main.c` keeps only signal globals +
loop locals; audio tones, capture preview and settings store live on `struct playos_shell`;
`main()` splits into init/loop/shutdown + trusted-event handler; five oversized functions split
into static helpers. **Covers:** C2/C3 · **Status:** implemented 2027-01-02 (`playos-shell` `13f1162`, pin
`playos-refdistro` `6b20f4a`). **Sequencing:** after P2-S4; before P2-S6.

**Pre-fix evidence & design (2027-01-02):** `main.c` had audio/capture/retry globals
(`:96-100,104-105,112-113,187,218`) beside the signal trio (`:83,86,90`); `settings.c:43-50`
had eight globals + static time-zone buffer (`:954`); `main()` was 796 lines (`:1250-2045`)
and five update/draw functions exceeded ~150 lines (`screen_settings_update` 430-762,
`screen_network_view_draw` 1677-1901, `screen_gallery_update` 416-625, `screen_users_update`
495-667, `network_draw_download_row` 1378-1527). Decisions locked:
`struct shell_ui_audio`/`shell_capture` pointers in `playos_shell` (calloc in `shell_init`,
freed in `shell_shutdown`; `shell.h` raylib-free); `struct shell_settings_ctx` in
`src/settings.h` embedded as `s->settings_ctx` with context APIs taking `s`
(`settings_load/apply/mark_dirty/flush/flush_now` unchanged; `test_settings` preserves ctx
across resets); `main()` -> `shell_init` (`:1250-1408`), `shell_handle_trusted_event`
(`:1595-1826`), `shell_loop` (`:1409/1431-2006`), `shell_shutdown` (`:2007-2045`); helper
splits for settings (hub/font/tabs/back), network (overview/wifi/downloads/cloud), gallery
(modal/viewer/grid), users (picker/power/manage/color/delete) and download row
(actions/state); no new suite (`ctest` 37/37, flag audit 36).

**Work packages (done):** T1 runtime blocks/audio/capture; T2 settings context +
callers/tests; T3 `main()` split; T4 five function splits; T5 tests/docs.

**Implementation (2027-01-02):** `playos-shell` `13f1162`, pin `playos-refdistro` `6b20f4a`:
`struct shell_ui_audio`/`struct shell_capture` in `main.c` behind `s->ui_audio`/`s->capture`
(`calloc` in `shell_init`, freed in `shell_shutdown`); `struct shell_settings_ctx settings_ctx`
embedded in `playos_shell`, all `settings.c` globals removed and context APIs take `s` (~20 src
calls + `test_settings` updated, ctx preserved across resets); `main()` is a 12-line
init/loop/shutdown wrapper with `shell_handle_trusted_event`; five functions split into static
helpers (`settings_update_*`, `network_draw_*`, `gallery_update_*`, `users_update_*`,
`download_row_draw_*`). Verification: clean + `PLAYOS_WERROR=ON` build, `ctest` 37/37, wiring
OK (24), flag audit OK (36), zero warnings; grep shows only the signal trio as `main.c`
globals and no `settings.c` globals. **Parked:** debug/session smoke of settings/gallery/users/
network and trusted event flow.

**Gotchas:** `shell.h` stays raylib-free; free runtime blocks after unload/`CloseWindow`; keep
`#ifdef PLAYOS_TRUSTED_IPC` balanced; preserve `settings_ctx` across test memsets; loop-local
PERF counters stay in `shell_loop`.
---

## P2-S6 — Design-unit tokenization and flag hygiene

**Goal:** replace recurring inline design-unit numbers with named tokens, drop the duplicate
focus-scale token, route store logging through the logging API and tighten compiler flags.
**Sequencing/status:** after P2-S5; **implementation-ready (reviewed 2027-01-02)**; not
scheduled. P2-S5 added no `* u` and its split helpers (`settings_update_*`, `network_draw_*`,
`gallery_update_*`, `users_update_*`, `download_row_draw_*`) are the token-pass targets.

**Evidence (2027-01-02):**
- Inline `* u` in `src/*.c`: 1038 (`grep -o '\*[[:space:]]*u\b'`); top files:
  `screen_network_view.c` 191, `screen_account.c` 89, `screen_library_view.c` 81,
  `screen_store_sources.c` 73, `screen_profile.c` 70, `screen_trophies.c` 67,
  `screen_store_detail.c` 58, `screen_store.c` 58, `screen_leaderboard.c` 57,
  `screen_account_register.c` 51, `screen_store_downloads.c` 40, `screen_media.c` 40,
  `screen_settings.c` 37, `xmb_ui.c` 27 (22 inside `xmb_draw_topbar` `:241-390`).
- Topbar hardcodes `42.0f` pill/settings, `34.0f` nav height, `16.0f` padding/gaps, `6.0f`
  radius, `24.0f`/`30.0f`/`20.0f` icons/avatar, `8.0f` user gap, `1.8f`/`3.2f` glow offsets.
- `ui_chrome.c:182` modal radius `h * UI_CARD_RADIUS_FRAC * 1.8f`; bar track/fill alphas are
  caller-supplied `struct ui_bar_colors` (no ui_chrome bar-alpha constants to tokenize).
- Duplicate `UI_FOCUS_SCALE`/`UI_FOCUS_SCALE_MOTION` both `1.05f` (`shell_tokens.h:122-123`);
  neither is referenced anywhere in `src/`, `include/` or `tests/`.
- Logging: `downloads.c:583-588` `dl_store_log` calls `fprintf(stderr)` (only stderr logging
  site; `main.c:715`, `settings.c:765,797` are file writes via `fprintf(f,…)`).
- Flags/pixels: `CMakeLists.txt:341` sets `-Wno-unused-parameter`; compiling the shell with
  `-Wunused-parameter` reports exactly 5 warnings (`screen_settings.c:822`,
  `screen_about.c:113`, `screen_developer.c:224`, `screen_account.c:859`,
  `screen_network_view.c:1402`). Hardcoded pixels at `render_util.c:255,310` (2 px SDF AA pad)
  and `layout_math.c:17` (24 px HUD floor).

**Decisions locked:**
1. **Tokens + helper.** In `shell_tokens.h` add `static inline float xmb_px(float design_px,
   float u)` (`return design_px * u;`) and design-space tokens: `XMB_TOPBAR_PILL_H 42`,
   `XMB_TOPBAR_NAV_H 34`, `XMB_TOPBAR_NAV_PAD_X 16`, `XMB_TOPBAR_GAP 16`,
   `XMB_TOPBAR_RADIUS 6`, `XMB_TOPBAR_SETTINGS_ICON 24`, `XMB_TOPBAR_AVATAR 30`,
   `XMB_TOPBAR_AVATAR_ICON 20`, `XMB_TOPBAR_USER_GAP 8`, `XMB_TOPBAR_GLOW_INNER 1.8`,
   `XMB_TOPBAR_GLOW_OUTER 3.2`; add `UI_MODAL_RADIUS_FACTOR 1.8f`,
   `UI_HUD_MIN_PX 24.0f`, `UI_SDF_AA_PAD_PX 2.0f`.
2. **Topbar migration.** Rewrite `xmb_draw_topbar()` (`xmb_ui.c:241-390`) to use tokens via
   `xmb_px(...)` for every size/gap/radius/icon/offset (normalize `32u` = 2×NAV_PAD_X, user
   width = 2×NAV_PAD_X + AVATAR + USER_GAP + text); topbar emits 0 inline numeric `* u`.
   Use `UI_MODAL_RADIUS_FACTOR` in `ui_chrome.c:182`; use `UI_HUD_MIN_PX` in
   `layout_math.c:17` and `UI_SDF_AA_PAD_PX` in `render_util.c:255,310` (add
   `#include "shell_tokens.h"`). Expected count: 1038 → 1016 (xmb_ui 27 → 5); record the
   remaining per-screen counts as the follow-up wave backlog.
3. **Duplicate token.** Delete `UI_FOCUS_SCALE_MOTION` (`shell_tokens.h:123`); keep
   `UI_FOCUS_SCALE` (one token remains).
4. **Logging.** Include `playos/playos_logging.h` in `downloads.c`; replace `dl_store_log` body
   with `PLAYOS_LOG_W("downloads", "%s", line ? line : "");`. Update CMake `downloads` test
   target (add `${PLAYOS_INCLUDE_DIR}` and `${PLAYOS_LIB}`) and `store_model` (add
   `${PLAYOS_LIB}`); shell already links `PLAYOS_LIB`.
5. **Flags.** Drop `-Wno-unused-parameter` from `CMakeLists.txt:341`; add `(void)<param>;` at
   the five functions above (`settings_draw_header`, `about_row`, `dev_draw_card`,
   `account_draw_actions`, `download_row_draw_state`).
6. **Tests.** Extend `tests/test_theme.c` (token values, `xmb_px` scaling, modal factor, HUD/SDF
   tokens) and `tests/test_layout_math.c` (HUD 24 px floor at small height); no new suite
   (`ctest` 37/37, flag audit 36); `downloads`/`store_model` suites verify the logging link.

**Work packages (not started):** T1 tokens+`xmb_px`+topbar/ui_chrome/pixel constants; T2 remove
duplicate; T3 downloads logging + CMake test links; T4 remove flag + 5 fixes; T5 tests/docs.

**Acceptance criteria:** topbar 0 inline numeric `* u` and total ≤1016; new tokens/helper used,
values identical (no visual change); duplicate removed; `downloads.c` has no `fprintf(stderr)`
and logging sweep clean; `-Wno-unused-parameter` removed with zero warnings; 2 px/24 px tokens
used; `ctest` 37/37, wiring OK (24), flag audit OK (36), `PLAYOS_WERROR=ON` clean.

**Verification:** clean + Werror build (also after flag removal); `ctest` 37/37; wiring/flag
guards; grep audits (`* u` count, `fprintf(stderr|perror`, token usage); debug/session
screenshot smoke of Home topbar (all palettes) and a Settings modal.

**Gotchas:** `xmb_px` avoids counting token×u as an inline literal and must preserve exact pixel
output; `xmb_px` lives in the pure tokens header; `render_util.c` needs the tokens include;
`downloads.c` test targets need `PLAYOS_LIB` + include path (they do not set
`-Wno-unused-parameter`); keep one `UI_FOCUS_SCALE`; file writes using `fprintf(f,…)` stay;
per-screen `* u` migration beyond the topbar is recorded follow-up backlog.

**Risk:** token renames can drift pixels — values stay identical; screenshot the topbar.
**Required repositories:** `playos-shell` (code, tests, `AGENTS.md`), `playos-refdistro` (pin),
`playos-memorymap` (status).
