# playos-shell — Phase 2 sprint write-ups

> **scope** detailed write-ups for the six Phase 2 (Wave 2) sprints of the shell maturity plan ·
> **last-verified** 2027-01-02 (P2-S1/P2-S2 implemented; P2-S3..S6 realigned after P2-S2) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~7.5k tokens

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

**Evidence:**
- `reduce_motion` is read only by `screen_home.c` (`:214,404,418,430,463,477,562`),
  `screen_settings.c:697,2179`, `screen_media.c:436,460`, `screen_users.c:480,1269` (plus
  `settings.c` persistence and `main.c:2067` background-phase gate).
- Animated screens that never read it: store family (`screen_store*.c`),
  `screen_network_view.c`, `screen_gallery.c`, `screen_account.c`,
  `screen_account_register.c`, `screen_trophies.c`, `screen_leaderboard.c`,
  `screen_system_view.c`, `screen_storage.c`, `screen_time.c`, `screen_about.c`,
  `screen_developer.c`, `screen_installer.c`, `screen_recovery.c`, `screen_splash.c`,
  `screen_game_detail.c`, `screen_library_view.c`.
- Per-screen easing/pulsing/scrolling/fades exist independently (e.g. scroll interpolation,
  focus scale, splash hold+fade, progress spinners). P2-S1's shared `ui_bar_draw()`/
  `ui_hold_gauge_draw()`/`ui_modal_begin()` (`ui_chrome.c:136-183`) and P2-S2's static
  `UI_UNAVAILABLE_LABEL`/`ui_unavailable_toast()` (`:185-195`) are immediate (no animation):
  hold/progress bars report functional state and must stay visible under reduce-motion, while
  callers' easing/pulse/fade animations respect the flag.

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
- Oversized functions: `screen_settings_update` `screen_settings.c:430-762` (~333 lines),
  `screen_network_view_draw` `:1677-1901` (~225), `screen_gallery_update` `:416-625` (~210),
  `screen_users_update` `:493-665` (~173), `network_draw_download_row` `:1378-1527` (~150).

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
  draw blocks from System/Installer/Recovery/Users/Gallery and P2-S2 removed the dead Settings
  branch and placeholder/clipping code; split the remaining bodies (current ranges above).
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
- 1038 inline `* u` occurrences in `src/*.c` (`grep -o '\*[[:space:]]*u\b'`); highest
  counts: `screen_network_view.c` (176), `screen_account.c` (82), `screen_library_view.c` (73),
  `screen_profile.c` (66), `screen_trophies.c` (61), `screen_store_sources.c` (56),
  `screen_store_detail.c` (50), `screen_leaderboard.c` (50), `screen_store.c` (49),
  `screen_account_register.c` (44), `screen_store_downloads.c` (38), `screen_media.c` (37).
- `xmb_ui.c:241-390` topbar hardcodes sizes/gaps/radii (`42.0f*u`, `16.0f*u`, `34.0f*u`,
  `24.0f*u`, `30.0f*u`, `20.0f*u`, `6.0f*u`, `8.0f*u`).
- Duplicate token: `UI_FOCUS_SCALE` and `UI_FOCUS_SCALE_MOTION` both `1.05f`
  (`shell_tokens.h:122-123`).
- Non-API logging: `downloads.c:583-588` `dl_store_log` calls `fprintf(stderr, …)`.
- P2-S1's shared helpers (`ui_chrome.c:136-183`) centralize modal radius
  (`UI_CARD_RADIUS_FRAC * 1.8f`) and bar track/fill alphas (0.10/0.30/0.35); these constants
  and the new `ui_chrome` metrics are tokenization candidates now that they occur once (P2-S2's
  `ui_unavailable_toast` adds no geometry).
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
