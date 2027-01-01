# playos-shell — Phase 2 sprint write-ups

> **scope** detailed write-ups for the six Phase 2 (Wave 2) sprints of the shell maturity plan ·
> **last-verified** 2027-01-01 (realigned after P1) · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~4.1k tokens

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

**Evidence:**
- Installer confirm path duplicated: `installer_confirm_start()` (`screen_installer.c:38-75`)
  repeats the prepare_install / start_installer / error-card sequence inlined again in the
  hold-A block (`screen_installer.c:132-181`, now fired by `shell_hold_confirm_update`).
- Progress bars: `draw_progress_bar()` in `screen_system.c:524-538` (used `:642`), while
  installer (`:380-397`), recovery (`:452-468`), Users (`users_draw_hold_bar` `:716-729`) and
  gallery (`:786-806`) draw their own bar geometry.
- Hold gauges now exist in all five modals via `shell_hold_confirm_progress()` (P1-S5);
  this sprint extracts the shared *visual* gauge: installer `screen_installer.c:388-397`,
  recovery `screen_recovery.c:460-468`, System `draw_hold_bar` `screen_system.c:540-552` used
  `:649-652`, Users `:716-729` used `:1071,1264`, gallery `:786-806`.
- Modal boilerplate: `ui_glass_modal_backdrop` + `ui_glass_panel` open-coded with repeated
  size/position/radius math at `screen_system.c:623,632`, `screen_recovery.c:440-441`,
  `screen_gallery.c:764-765,839-840,905-906,989`, `screen_users.c:1031-1045` (`users_draw_modal_box`,
  used `:1060,1077,1120,1171,1231`) and `screen_installer.c:357`.

**Work packages:**
- **P2-S1-T1 Shared progress bar.** One `ui_progress_bar_draw(x, y, w, h, percent, colours)`
  in `ui_chrome`; adopt in System, Installer, Recovery (and any other bar).
- **P2-S1-T2 Shared hold gauge.** A gauge renderer driven by the `shell_hold_confirm` progress
  from P1-S5; adopt in installer/recovery and other confirm modals.
- **P2-S1-T3 Shared modal helper.** One helper computing the safe-area box and drawing
  backdrop + panel (e.g. `ui_modal_begin(s, wfrac, hfrac, &bx, &by, &bw, &bh)`); replace the
  open-coded blocks in System, Recovery, Gallery, Users.
- **P2-S1-T4 Installer confirm dedupe.** Keep a single `installer_confirm_start()` path and
  have the P1-S5 hold completion call it; delete the inlined duplicate sequence
  (`screen_installer.c:132-181`).
- **P2-S1-T5 Tests.** Extract any pure geometry (modal box, bar fill clamp) to a host test
  registered with `add_shell_test()` (extend `layout_math`/`ui_metrics` tests).

**Acceptance criteria:**
- [ ] One progress-bar drawing path; grep shows no duplicate bar math in system/installer/recovery.
- [ ] One confirm-gauge renderer driven by the shared confirm model.
- [ ] Modal backdrop/panel creation goes through one helper; no screen repeats the geometry block.
- [ ] `installer_confirm_start()` is the only copy of prepare/start/error sequence.
- [ ] `ctest` 35/35 (plus new pure tests), wiring green, zero warnings.

**Verification:** host tests for pure helpers; before/after screenshots of one modal, one
progress state and one confirm per affected screen (dev/session run) to prove visual parity.

**Risk:** drawing refactors can shift pixels — capture before/after screenshots per screen.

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
  (`:1435-1448`), `%.60s` (`screen_gallery.c:534,768,778`),
  `%.20s`/`%.42s`/`%.17s` (`screen_settings.c:195,1617,1803`),
  `%.64s`/`%.127s` (`screen_account.c:147,774`, `screen_account_register.c:166-211`) — display
  truncation baked into `snprintf` widths while `_clipped` renderers also exist.

**Work packages:**
- **P2-S2-T1 Stale Settings branch.** Remove the unreachable storage toast branch (or map the
  index to `SCREEN_STORAGE`); keep the hub index mapping and `settings_hub_model` tests aligned.
- **P2-S2-T2 One placeholder pattern.** Define one presentation for parked surfaces (single
  wording + action feedback), apply to Media/Network/Profile/Library, and keep the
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
  `screen_settings.c:700,2182`, `screen_media.c:435,459`, `screen_users.c:480,1274` (plus
  `settings.c` persistence and `main.c:2067` background-phase gate).
- Animated screens that never read it: store family (`screen_store*.c`),
  `screen_network_view.c`, `screen_gallery.c`, `screen_account.c`,
  `screen_account_register.c`, `screen_trophies.c`, `screen_leaderboard.c`,
  `screen_system_view.c`, `screen_storage.c`, `screen_time.c`, `screen_about.c`,
  `screen_developer.c`, `screen_installer.c`, `screen_recovery.c`, `screen_splash.c`,
  `screen_game_detail.c`, `screen_library_view.c`.
- Per-screen easing/pulsing/scrolling/fades exist independently (e.g. scroll interpolation,
  focus scale, splash hold+fade, progress spinners).

**Work packages:**
- **P2-S3-T1 Animation inventory.** Enumerate every animation per screen with `file:line`
  (easing, pulse, scroll, fade, spinner, splash) and record the intended reduce-motion state.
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
  sub-functions by section (navigation, actions, draw blocks).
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
- Compile flags: `-Wall -Wextra -Wno-unused-parameter` (`CMakeLists.txt:339`; `PLAYOS_WERROR`/
  `PLAYOS_SANITIZE` exist since P1-S6); hardcoded pixel bits remain in `render_util.c:255,310`
  (2 px AA margin) and `layout_math.c:17` (24 px HUD floor).

**Work packages:**
- **P2-S6-T1 Tokens for recurring metrics.** Add named tokens in `shell_tokens.h` for common
  pill heights, icon sizes, gaps, radii and the topbar cluster; migrate `xmb_ui.c` topbar first,
  then per-screen passes in waves; record before/after inline counts.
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
