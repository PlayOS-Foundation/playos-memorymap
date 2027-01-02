# playos-shell — Phase 2 sprint write-ups

> **scope** detailed write-ups for the six Phase 2 (Wave 2) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P2-S1/P2-S2/P2-S3 implemented; P2-S4 implementation-ready; P2-S5..S6 realigned after P2-S3) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01/02), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~10.0k tokens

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

**Primary outcome:** the dead Settings storage toast branch is gone; every parked surface uses
one `Not available yet` label/toast helper; display clipping is done by the `_clipped` renderers
only, with full field-width buffers and a documented allowlist for field-capacity copies.

**Covers:** B5, B7 · **Sequencing:** independent; after P1-S5 (`shell_toast_push`), P2-S1
(`ui_chrome` helpers) and P2-S6 (token names) where touched. **Status:** implemented
2027-01-02 (`playos-shell` `2036817`, pin `playos-refdistro` `9e813e4`).

**Evidence (pre-fix):**
- Settings dead branch: `screen_settings.c:482-488` — `idx == 7` opens `SCREEN_STORAGE`, `:484`
  `idx == 8` opens `SCREEN_SYSTEM`, so the trailing `else` (`shell_toast_push(..., "Storage &
  saves tools are coming soon")`, `:486-489`) is unreachable for the 9-card hub
  (`settings_hub_cursor` 0..8; `settings_hub_model` has grid/scroll only).
- Parked surfaces: Media search `screen_media.c:470`, tile A `:493-496`, Audio & HDR `:511`
  (comment `:7` says "coming-soon toast"); Network card actions `screen_network_view.c:212,217`,
  spotlight `d->tag/button/values` `:755-780`, service badges `:1061-1066`, Cloud/Remote tab
  cards `:1884-1893`; Profile editing `screen_profile.c:179`; Library sort `screen_library_view.c:615`
  with static sort rows `:306-332` (Library search/filter are implemented — search via
  `library_search_start()`/OSK, filter via L1/R1; only sort is parked).
- Display truncation in `snprintf`:
  - `screen_network.c:347,372,457,544,557,568` (`n->message[96]`, SSID up to 63 chars; full
    texts fit) + log lines `:399,412,545,558`;
  - `screen_network_view.c:436` title, `:650` passphrase title (`:652` drawn **unclipped**),
    `:1042` subtitle (`char subtitle[96]` too small for full title + `• 100%`),
    `:1435-1448` subtitle `%.100s` (fields up to 128) and `:1452` title drawn **unclipped**;
  - `screen_settings.c:195` network summary `%.42s` (summary buffer 96 fits full SSID),
    `:1617` `"Pairing with %.20s..."` (name[64], msg[112] fits full);
  - `screen_gallery.c:534` `"Moved to %.60s"` (album max 63, msg[96]), `:767,777` delete
    prompts `%.60s` (line[192], already drawn clipped);
  - `screen_account.c:774` `"Unlink %.64s from %.64s?"` (title[256] fits account[96]+profile[65],
    `:777` drawn **unclipped**);
  - `screen_store_sources.c:369,394` `"Refreshing %.116s"` into `message[128]` (store name up
    to 128; widen state buffer), `:492` key fingerprint `%.12s...`, `:553` add-summary
    `%.24s/%.24s/%.36s` (fields id[64]/name[128]/url[512]);
  - `main.c:1963` update-failure toast `%.150s` (error[128], toast[192] fits);
  - `cloud_models.c:384` `cloud_player_label` `%.48s` into `r->player[96]` (caller
    `screen_leaderboard.c:401` already clips).
- Legitimate non-display `%.Ns` (allowlist): buffer/field-capacity copies
  `settings.c:392,850`, `store_backend.c:285`, `shell_probes.c:71,188`,
  `screen_account.c:147-161`, `screen_account_register.c:166-211`,
  `screen_trophies.c:105`, `screen_settings.c:1803` (`address[18]` full width), JSON
  serialization `cloud_seen.c:69,71`, and the `%.0s` format-argument trick
  `screen_leaderboard.c:345`; P2-S2 adds the update-failure toast capacity copy
  `main.c:1963` (`"Update failed: %.127s"`, error[128] into toast[192], because GCC cannot
  bound `%s` across the struct field).
- Stitch gap register (`docs/stitch-screen-contract.md:153-166`) still says "placeholder tabs"
  / "non-navigable placeholders"; keep wording aligned with the chosen presentation.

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
- Local continuous easing exists only in three screens, all already gated by `reduce_motion`:
  Home (`screen_home.c:462-481` tile position/scroll, `:560-568` title fade; gates
  `:214,404,418,430,463,477,562`; busy `:428-437`), Media (`screen_media.c:456-464` tile
  position; gates `:436,460`; busy `:434-439`), Users (`screen_users.c:474-490`
  `users_anim_tick`; gates `:480,1269`; busy `:1265-1273`).
- Shared backdrop waves/particles use `bg_anim_time` (`shell_effects.c:29,68,98`); the main
  loop advances it only while busy and `!reduce_motion` (`main.c:2066-2070`), so every screen
  drawing the shared backdrop already freezes its phase under reduce-motion.
- Splash is the one ungated animation: 1.80 s hold + 0.55 s smoothstep fade
  (`screen_splash.c:24-25,63-75`; enter `:82`, update `:92`, busy `:118`) and the splash
  effects (`shell_effects.c:144-200`) drive 3 ribbons + 34 particles from `elapsed_time`
  (`:161`) instead of `bg_anim_time`.
- The screens named in the original review (store family, network_view, gallery, account,
  account_register, trophies, leaderboard, system_view, storage, time, about, developer,
  installer, recovery, game_detail, library_view) have no local eased/pulse/spinner
  animation: busy flags are functional (`screen_trophies_busy`/`screen_leaderboard_busy` =
  `refreshing`), recovery scroll auto-repeat is functional (`screen_recovery.c:310-325`),
  progress/hold bars are immediate data (`ui_bar_draw`/`ui_hold_gauge_draw`, P2-S1), live
  diagnostics are data updates, and the shared backdrop is frozen by the main gate.
- P2-S1 `ui_bar_draw`/`ui_hold_gauge_draw`/`ui_modal_begin` (`ui_chrome.c:136-183`) and P2-S2
  `ui_unavailable_toast` (`:185-195`) are immediate; bars must stay visible under
  reduce-motion. `shell_transition.c` (pure fade/slide timing) is tested by `test_transition`
  but has no production caller (S81/82 reverted) and is out of scope.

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
**Status:** placeholder — **implementation-ready (reviewed 2027-01-02)**; not scheduled.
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

**Work packages (not started):** T1 registry + `.def` + `SCREEN_COUNT`; T2 rewire dispatch in
`main.c`; T3 update `check-screen-wiring.sh`; T4 `screen_registry` suite + AGENTS/memory-map
counts.

**Acceptance criteria:** one `.def` row per enum (new screen = enum + row + module; guard
catches missing/dups); no per-screen switch left for scene/topbar/enter/update/draw/plain-debug/
hud/busy; all debug names resolve as before; `test_screen_registry` passes; `ctest` 37/37,
wiring OK (24), flag audit OK (36), zero warnings.

**Verification:** clean + `PLAYOS_WERROR=ON` build; `ctest` 37/37; wiring/flag guards; debug
smoke (home/detail/settings/recovery/users/unknown) + PERF scene check.

**Gotchas:** keep switch state writes before enter; splash stays outside the
table; keep `shell_store_busy` global (per-screen wrappers differ); preset canonical names
(`users`/`settings`/`recovery`/`game_detail`/`store_detail`/`store_downloads`) precede lookup;
test needs only `shell.h` + `.def`.

**Risk:** mechanical swap — land with guard+tests; debug smoke. **Required repositories:**
`playos-shell`, `playos-refdistro` (pin), `playos-memorymap`.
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
- Oversized functions: `screen_settings_update` `screen_settings.c:430-762` (~333 lines),
  `screen_network_view_draw` `:1677-1901` (~225), `screen_gallery_update` `:416-625` (~210),
  `screen_users_update` `:495-667` (~173), `network_draw_download_row` `:1378-1527` (~150).
- P2-S3 added `src/motion.[ch]` + the `shell_motion_enabled()` inline (no struct fields or
  globals) and moved Home/Media/Users easing through `shell_motion_ease()`; `screen_users.c`
  gained 2 lines, shifting `screen_users_update` from `:493-665` to `:495-667`.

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
  draw blocks from System/Installer/Recovery/Users/Gallery, P2-S2 removed the dead Settings
  branch and placeholder/clipping code, and P2-S3 moved Home/Media/Users easing through
  `shell_motion_ease()` (busy checks via `shell_motion_enabled()`); preserve those calls when
  splitting the remaining bodies (current ranges above).
- **P2-S5-T5 Tests.** Update `test_shell_state`/`test_shell_paths` if signatures move (new
  suites via `add_shell_test()`); add no behaviour change.

**Acceptance criteria:**
- [ ] Only signal-handler state remains as mutable file-scope globals in `main.c`, documented;
      or the invariant text matches reality.
- [ ] `main()` is under ~200 lines; the five named functions are split into named helpers.
- [ ] All 36 host suites and wiring pass; debug-screen smoke shows no behavioural change.
- [ ] Zero warnings.

**Risk:** broad mechanical refactor — land in small commits (globals first, then `main` split,
then function splits) with tests/session smoke between each.

---

## P2-S6 — Design-unit tokenization and flag hygiene

**Goal:** replace recurring inline design-unit numbers with named tokens, drop the duplicate
token, route logging through the API and tighten compiler flags where feasible.

**Evidence:**
- 1038 inline `* u` occurrences in `src/*.c` (`grep -o '\*[[:space:]]*u\b'`, re-counted
  2027-01-02); highest counts: `screen_network_view.c` (191), `screen_account.c` (89),
  `screen_library_view.c` (81), `screen_store_sources.c` (73), `screen_profile.c` (70),
  `screen_trophies.c` (67), `screen_store_detail.c` (58), `screen_store.c` (58),
  `screen_leaderboard.c` (57), `screen_account_register.c` (51), `screen_store_downloads.c`
  (40), `screen_media.c` (40), `screen_settings.c` (37), `xmb_ui.c` (27).
- `xmb_ui.c:241-390` topbar hardcodes sizes/gaps/radii (`42.0f*u`, `16.0f*u`, `34.0f*u`,
  `24.0f*u`, `30.0f*u`, `20.0f*u`, `6.0f*u`, `8.0f*u`).
- Duplicate token: `UI_FOCUS_SCALE` and `UI_FOCUS_SCALE_MOTION` both `1.05f`
  (`shell_tokens.h:122-123`).
- Non-API logging: `downloads.c:583-588` `dl_store_log` calls `fprintf(stderr, …)`.
- P2-S1's shared helpers (`ui_chrome.c:136-183`) centralize modal radius
  (`UI_CARD_RADIUS_FRAC * 1.8f`) and bar track/fill alphas (0.10/0.30/0.35); these constants
  and the new `ui_chrome` metrics are tokenization candidates now that they occur once (P2-S2's
  `ui_unavailable_toast` adds no geometry).
- Compile flags: `-Wall -Wextra -Wno-unused-parameter` (`CMakeLists.txt:340`; `PLAYOS_WERROR`/
  `PLAYOS_SANITIZE` exist since P1-S6); hardcoded pixel bits remain in `render_util.c:255,310`
  (2 px AA margin) and `layout_math.c:17` (24 px HUD floor).
- P2-S3 added `motion.c/.h` (pure easing, no `* u`/design-unit constants) and the `motion`
  suite; it adds no token candidates beyond P2-S1's helpers.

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
- [ ] `ctest` 36/36, wiring green.
