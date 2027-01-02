# playos-shell — review and maturity proposal

> **scope** prioritized polish and maturity work for the shell module, derived from a full-tree review ·
> **last-verified** 2027-01-02 · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~6k tokens
>
> **status (2027-01-02):** findings A1–A2 + SHELL-05 are implemented in P1-S1 (`ff7aaa6`),
> A3–A5 in P1-S2 (`a2c092e`), A6–A7 in P1-S3 (`13d8755`), A8/B1 in P1-S4 (`561752e`,
> pin `b57b136`), B2–B3 in P1-S5 (`2280a2f`, pin `9e7a0b3`), D1–D2 in P1-S6 (`afe3a8f`,
> pin `896fd39`), D4 in P1-S7 (`f32a7e7`/`555bca2`, pin `1b184b6`), P2-S1 (`a3d7827`,
> pin `b3bc278`), P2-S2 (`2036817`, pin `9e813e4`), P2-S3 (`1efc668`, pin `8a06367`),
> P2-S4 (`309937d`, pin `fb798a4`), P2-S5 (`13f1162`, pin `6b20f4a`), P2-S6 (`75bd80c`,
> pin `c500b0b`), P3-S1 (`b66e69f`, pin `407eb6a`), P3-S2 (`857926a`, pin `3830500`),
> P3-S3 (`806db3e`, pin `e8051ea`), P3-S4 (`e7d93c5`, pin `0e2f660`) and P3-S5 (`2b51adb`,
> pin `4a69e82`); **Phase 1 is complete**, **Phase 2 is complete**, and Phase 3 S1–S5 are
> implemented (Phase 3 complete). **Phase 4** closes the parked verification/CI/localization
> items from Phases 1–3: P4-S1–P4-S5 implemented 2027-01-02 — **Phase 4 complete** (P4-S2
> device validation incl. s2idle resume; P4-S4 scripted-input smoke `5e612e2`; P4-S5
> localization + OSK keypad latch + ARP-retry check, shell `64d7af4`, refdistro `97fcac5`,
> spec `a2a21a9`). Line references in the original finding text describe the pre-fix tree.

Part of the [Maturity index](../../MATURITY/README.md) (OS review: [`playos-maturity.md`](../../playos-maturity.md)).

A read-only review of the whole shell tree on 2027-01-01: 24 enum screens, 28 `screen_*.c`,
~41k lines in `src/` + `include/`, 32 host suites (all green), zero compiler warnings on
rebuilt shell sources. Findings cite `playos-shell/<path>:<line>`. Complements
[`index.md`](index.md), [`architecture.md`](architecture.md), [`devquality.md`](devquality.md),
[`issues.md`](issues.md) and [`restructure.md`](restructure.md).

## Verdict

The shell is in good shape for an MVP: the token system is centralized with no stray hex
colours, layout uses fractions/design units, `B`=back/`A`=select holds, `exit()` only appears in
a forked scan child, idle settles at 1 fps via `poll()`, and the pure-model tests are meaningful.
The debt clusters in four areas: blocking work on the render thread, dead/no-op UX paths,
dispatch and state-ownership boilerplate, and quality infrastructure.

## A. Correctness and robustness (highest value, mostly small fixes)

1. **Per-frame blocking I/O in draw paths.** `screen_recovery.c:237-278` re-opens and reads the
   last 8 KB of a log file *every drawn frame*; `screen_library_view.c:156-168` runs `statvfs()`
   every frame for the footer. Move both to load-on-enter/cached refresh. This is the same class
   as the still-open SHELL-05 (`screen_installer.c` `/sys/block` scan, `screen_settings.c:345-388`
   `mount()` probe, `/data/updates` scan on screen entry) — the `mount()` call can stall the UI
   outright and deserves to go to init or a worker thread.
2. **Fabricated fallback value.** On `statvfs` failure `library_storage_text` reports
   `"428 GB Free"` (`screen_library_view.c:166`) — it should show "Storage unavailable", never a
   magic number.
3. **Non-async-signal-safe signal handler.** `handle_signal` (`main.c:389-396`) calls
   `PLAYOS_LOG_I` before setting the exit flag; reduce to setting an atomic flag and log after the
   loop exits.
4. **Input device recovery after suspend.** `input.c:1213-1219` reopens only the gamepad fd on
   `ENODEV`; reserved and touch fds are never reopened. Also `shell_input_open_reserved_nodes`
   (`input.c:389`) resets the count without closing prior fds, and the comment at `:375-383`
   claims "exactly once" while the code opens every non-gamepad match.
5. **Profile id validation gap.** `screen_users.c:213,218` copies the raw `id` into
   `s->profile_id` and `PLAYOS_PROFILE_ID` even after `settings_set_profile` rejected it and fell
   back to `default`. Use one validated canonical id for both.
6. **Theme bugs.** The high-contrast accent lift (`*0.6+0.4`) is duplicated in two places
   (`shell_theme.c:182-186` and `:326-330`); the focus ring ignores the chosen accent (`:212-214`
   feeds `focus_*` from the XMB palette), so the accent picker preview doesn't match the actual
   focus ring.
7. **Shader edge cases.** Gradient shader divides by `range.y - range.x` which can approach zero
   at small sizes and sets `s_gradient_ready` true even when uniforms resolved to `-1`
   (`render_util.c:646,663-666`); the SDF path sets `id=0` without `UnloadShader` (`:166-202`).
8. **Dead production code.** `hud_model_build` (`hud_model.c:70`) is called only by its test; five
   `shell_*_state_reset` hooks in `shell_screen_state.c` (`home/library_view/time/media/profile`)
   have no production caller — screens reset inline instead — while
   `docs/stitch-screen-contract.md` still cites them and `test_shell_state` tests dead code.
   Either wire them into screen entry or delete and update docs/tests.

## B. UX consistency and polish

1. **Key hints render nothing.** `ui_hint_bar_draw` / `ui_hint_row_draw` (`ui_chrome.c:109-125`)
   are no-ops, yet ~22 call sites across about/installer/recovery/gallery/game detail/storage/time
   still construct hint arrays. Either bring back a compact shared hint row (the screens still lay
   out for it) or strip the dead hint plumbing. Same for `xmb_draw_hint_row` /
   `xmb_draw_home_footer`.
2. **Inconsistent destructive confirmation.** Power restart/off and gallery delete confirm on a
   single A press; installer requires 3 s hold-A; recovery 1.5 s hold-A. Extract one
   `shell_hold_confirm` model/component with a consistent threshold and reuse it.
3. **Parallel toast systems.** `screen_gallery.c:60` and `screen_users.c:134` implement local
   `show_message` variants alongside the shared `shell_toast_push`/`shell_set_toast`; converge on
   the shared one.
4. **Copy-pasted UI blocks.** Installer confirm flow is duplicated (`screen_installer.c:39-76`
   vs `:130-194`); progress bar and hold-A gauge drawing are repeated in system/installer/recovery;
   modal backdrop boilerplate repeats. Consolidate into shared helpers alongside the hold-confirm
   work. Resolved in P2-S1 (2027-01-02): shared `ui_bar_draw`/`ui_hold_gauge_draw`/
   `ui_modal_begin`, single `installer_confirm_start()` path.
5. **Stale placeholders.** The Settings hub's fallback toast
   `"Storage & saves tools are coming soon"` (`screen_settings.c:487`) sits behind the now-real
   Storage screen (`idx == 7`); remaining "coming soon" strings live in Media, Network Cloud tab,
   Profile editing, Library sort. Either finish the cheap ones or standardize the "not available
   yet" presentation. Resolved in P2-S2 (2027-01-02): shared `UI_UNAVAILABLE_LABEL`/toast; dead
   Settings branch removed.
6. **Reduce-motion coverage is partial.** Only home/settings/media/users honor `reduce_motion`;
   animated store/network/gallery/account/trophies/splash screens ignore it. Resolved in P2-S3
   (2027-01-02): only Home/Media/Users ease locally, the shared backdrop is frozen by the main
   loop and the splash is skipped; contrast is asserted in `test_theme`.
7. **Text clipping consistency.** Dozens of `%.40s`/`%.60s` truncations duplicate the `_clipped`
   renderer; pick one mechanism so names aren't silently cut at arbitrary widths. Resolved in
   P2-S2 (2027-01-02): full-field buffers + `_clipped` renderers; allowlist only.

## C. Architecture and maintainability

1. **Collapse the screen dispatch lists.** Adding a screen requires touching ~8 places in
   `main.c` (scene name `:77-106`, enter `:1105-1130`, update `:1993-2018`, draw `:2083-2108`,
   `hud_owns` `:2112-2144`, busy predicates `:2028-2055`, topbar section `:1010-1021`, debug routes
   `:1243-1404`). A `struct shell_screen` descriptor table with function pointers and metadata
   removes the drift risk; `tools/check-screen-wiring.sh` can keep guarding the table invariants.
   Resolved in P2-S4 (2027-01-02): `src/shell_screens.def` + `shell_screens.c` registry and
   lookup dispatch; `main.c` has no per-screen switches left.
2. **State ownership reality.** `main.c` has ~12 file-scope mutable globals (four tones,
   `g_audio_ready`, thumbnail, `g_game_foreground`, retry timers), plus `settings.c:43-50` keeps an
   entire 8-variable global store outside `struct playos_shell`. Either fold these into the struct
   (or a passed context) or relax and document the invariant honestly. Resolved in P2-S5
   (2027-01-02): runtime audio/capture blocks on `playos_shell`; settings store in
   `s->settings_ctx`; only the signal-handler trio remains in `main.c`.
3. **Split `main()`** (~887 lines, `main.c:1399-2285`) into init, loop, and event handlers; split
   the largest update/draw functions (`screen_settings_update` ~342 lines,
   `screen_network_view_draw` ~269, `screen_gallery_update` ~203). Resolved in P2-S5
   (2027-01-02): `shell_init`/`shell_loop`/`shell_shutdown` + `shell_handle_trusted_event`;
   five large functions split into named static helpers.
4. **Tokenize the recurring design-unit constants.** ~872 inline `* u` magic numbers remain in
   screens (e.g. `xmb_ui.c:307-458` topbar pill/icon/gap sizes, `screen_leaderboard.c`). Define
   tokens for pill heights, gaps, radii, icon sizes and migrate incrementally. Also drop the
   duplicate `UI_FOCUS_SCALE`/`UI_FOCUS_SCALE_MOTION` (`shell_tokens.h:123`). Resolved in P2-S6
   (2027-01-02): `xmb_px()` + topbar/pixel tokens; duplicate removed; topbar 0 inline `* u`
   (total 1038 -> 1014), remaining per-screen waves recorded as backlog.
5. **Logging/flag hygiene.** `downloads.c:586` uses `fprintf(stderr)` instead of the logging API.
   CMake compiles with `-Wno-unused-parameter` (`CMakeLists.txt:339`; P1-S6 added `PLAYOS_WERROR`/`PLAYOS_SANITIZE`); tighten if feasible
   after cleanup. Resolved in P2-S6 (2027-01-02): store logger uses `PLAYOS_LOG_W`, flag removed
   with the five unused-parameter sites fixed.

## D. Quality infrastructure, assets and docs

1. **No CI in this repo.** `CONTRIBUTING.md` claims `-Werror` and "CI layers 1–5", but there is no
   `.github/` and flags are `-Wall -Wextra -Wno-unused-parameter`. Add a workflow (configure +
   build + `ctest` + `check-screen-wiring.sh`), optionally `-Werror` and an ASan/UBSan job, or
   correct the doc.
2. **CMake test ergonomics.** Each test repeats its own source list (drift-prone), and the
   `-UNDEBUG` loop hardcodes 29 of the 35 test names, so the other six silently skip the
   assert-enabled rebuild.
   Replace with one `add_shell_test()` helper and loop over registered targets.
3. **Close the screen/loop test gap (SHELL-01).** Extract pure logic that's currently trapped in
   screens: installer disk predicates, gallery album path ops, recovery log-tail ring buffer, users
   name validation, system action label/value tables. More powerfully, **add a headless smoke
   harness** using the existing S135 session mode / headless Weston plus `playos session
   --screenshot` to start the shell, navigate via injected input, and capture a few key screens —
   that would convert much of today's Ally-only verification into CI-runnable evidence. Pure
   models done in P3-S1 (2027-01-02): installer/user/system models + gallery path helpers
   (37 -> 40 suites); headless harness done in P3-S2 (2027-01-02, `857926a`): the shell `smoke`
   CI job boots the real shell under headless Weston and captures the 10-screen matrix.
4. **Documentation truth pass.** `README.md` listed 5 screens and "Library default / Start
   opens settings"; counts (122 files/~38.4k lines/28 suites/23 screens) were stale across the
   memory-map and workspace AGENTS; and `AGENTS.md`'s "do not read the filesystem for game
   metadata" contradicted the shell spec's Game Discovery and the `/data/games` scan in
   `screen_library.c`/`library_live.c`. Resolved in P1-S7 (35 suites / 24 screens everywhere).
5. **Asset compliance.** Resolved in S154 + P3-S3 (2027-01-02): `assets/xmb/library/*.png` are
   original MIT placeholder covers with LICENSE/README; `PressStart2P`/`VT323` were removed;
   fonts are deterministic 96-codepoint subsets (`tools/subset-fonts.sh`, 2,623,680 → 249,248
   B, originals in `tools/fonts/full/`; IBM Plex shipped as PlayOS Sans/Mono, Ubuntu as
   "Ubuntu derivative PlayOS"); asset license gate + subset `--check` run in `license.yml`.
6. **Long-run/power polish.** Backend timing uses `CLOCK_MONOTONIC` (`rcore_playos.c:585-591`), so
   `elapsed_time`-driven timers (toasts, retry timers) freeze across suspend — decide if
   `CLOCK_BOOTTIME` is wanted where wall-clock behavior matters.
7. **Localization readiness.** Resolved in P3-S5 (2027-01-02): `shell_str()` seam + audited
   first slice (9 files), per-profile `language` setting (en + fallback), 291-codepoint subset
   pipeline with pseudo-locale overflow checks; 31 remaining files are on
   `tools/check-strings.allowlist` for follow-up extraction.

## Phased sprint plan

The proposal's three-wave sequencing is formalised as three sequential phases below. Sprint
titles and summaries here are **placeholders**: each becomes a
`playos-spec/src/sprints/**` document (and gets a spec numbering) when it is scheduled. Local
IDs `P<n>-S<n>` map one phase to its sprints;
"Covers" points at the findings in this page. Phase 1 and Phase 2 are complete; Phase 3 builds
on their shared helpers/guards and refactors (`hold_confirm`, toasts, hint removal,
`add_shell_test()`/CI, docs truth, screen registry, state ownership and tokens).

### Phase 1 — Correctness and guard-rails (Wave 1)

Goal: stop render-thread stalls, close the small correctness and validation gaps, restore
CI/test guard-rails, and remove dead or no-op UI paths. Low risk, mostly self-contained fixes;
no architectural change.

| Sprint | Placeholder title | Placeholder summary | Covers |
|---|---|---|---|
| P1-S1 | Render-thread I/O sweep | Move per-frame file work out of draw paths (Recovery log read once on enter, Library free-space cached with an honest "Storage unavailable" fallback) and defer blocking probes (Settings `mount()` payload check, Installer `/sys/block` scan, `/data/updates` scan) to init or a worker. | A1–A2, SHELL-05 |
| P1-S2 | Input, signal and profile-id hardening | Make the signal handler async-signal-safe (flag only, log after loop exit); reopen reserved/touch fds after `ENODEV`/resume and close prior reserved fds on re-init; validate the profile id once and use the canonical value for `s->profile_id` and `PLAYOS_PROFILE_ID`. | A3–A5 |
| P1-S3 | Theme and shader correctness | One effective-accent helper used by tokens, `shell_accent_rgb()` and Settings swatches; accent-aware focus ring; `render_math` gradient span/uniform guards; SDF/gradient shader release on the failure path. | A6–A7 |
| P1-S4 | Dead-code and hint-plumbing cleanup | Wire the dead `shell_*_state_reset` hooks at their real points or delete them (with `test_shell_state`/docs), retire the dead `hud_model_build` path, and remove the 34 dead hint call sites plus the no-op hint/footer plumbing and `xmb_layout` (bottom hint bars were retired in S79/S80). | A8, B1 |
| P1-S5 | Confirm and toast consistency | Extract one `shell_hold_confirm` model with documented per-action hold durations (default 1.5 s, installer 3.0 s) for installer/recovery/System+Users power, update-restart, profile-delete and gallery actions, and converge gallery/users `show_message` onto `shell_toast_push`/`shell_set_toast`. | B2–B3 |
| P1-S6 | CI and CMake test ergonomics | Add a `.github` workflow (configure + build + `ctest` + `check-screen-wiring.sh`, optional `-Werror`/sanitizer job) or correct `CONTRIBUTING.md`; replace per-test source lists with an `add_shell_test()` helper and loop `-UNDEBUG` over registered targets. | D1–D2 |
| P1-S7 | Documentation truth pass | Refresh README/AGENTS/memory-map counts (screens, suites), fix the stale screen list and navigation text, and reconcile the "no runtime filesystem reads" rule with the spec's Game Discovery and `library_live.c` scan. | D4 |

Detailed, implementation-ready write-ups for each Phase 1 sprint (outcomes, locked decisions,
task breakdown, test strategy, gotchas): [`maturity-phase1.md`](maturity-phase1.md).
**P1-S1 … P1-S7 are implemented (2027-01-01): `ff7aaa6`, `a2c092e`, `13d8755`, `561752e`, `2280a2f`, `afe3a8f`, `f32a7e7` — Phase 1 complete**
— evidence and parked checks in their write-ups.

### Phase 2 — Consistency and structure (Wave 2)

Goal: reduce duplication in screens and dispatch, bring UX feedback rules into one system, and
make the shell's structure match its documented invariants.

| Sprint | Placeholder title | Placeholder summary | Covers |
|---|---|---|---|
| P2-S1 | Shared UI building blocks | Extract shared progress-bar, hold-A gauge, and modal-backdrop helpers; replace the duplicated installer confirm flow with one shared path built on P1-S5's confirm model. | B4 |
| P2-S2 | Placeholder and copy sweep | Remove the stale Settings "Storage & saves tools are coming soon" fallback (Storage screen exists), finish or standardise the remaining "coming soon" surfaces, and unify text clipping on the `_clipped` renderer. | B5, B7 |
| P2-S3 | Motion and visual-accessibility pass | Extend `reduce_motion` honouring to every animated screen (e.g. store family, network, gallery, account, trophies, leaderboard, splash) and review focus/contrast with the palette and accent choices. | B6 |
| P2-S4 | Screen registry and dispatch table | Introduce a `struct shell_screen` descriptor table replacing the ~8 parallel switch/strcmp lists in `main.c` (scene, enter, update, draw, `hud_owns`, busy, topbar, debug route), keeping `check-screen-wiring.sh` guarding it. | C1 |
| P2-S5 | State ownership and `main.c` decomposition | Move the `main.c` file-scope globals and the `settings.c` global store into `struct playos_shell`/a context (or document the exception), and split `main()` plus the largest update/draw functions. | C2–C3 |
| P2-S6 | Design-unit tokenization and flag hygiene | Tokenize recurring design-unit constants (topbar pill/icon/gap/radius sizes), drop the duplicate focus-scale token, replace `fprintf` logging in `downloads.c`, and tighten compiler flags where feasible. | C4–C5 |

Detailed write-ups for each Phase 2 sprint: [`maturity-phase2.md`](maturity-phase2.md).
**P2-S1 … P2-S6 are implemented (2027-01-01/02):** `a3d7827`/`b3bc278`, `2036817`/`9e813e4`,
`1efc668`/`8a06367`, `309937d`/`fb798a4`, `13f1162`/`6b20f4a`, `75bd80c`/`c500b0b` — **Phase 2
complete** — evidence and parked checks in their write-ups.

### Phase 3 — Maturity and coverage (Wave 3)

Goal: convert device-only verification into repeatable automation, finish asset compliance, and
close the remaining long-run/localization gaps.

| Sprint | Placeholder title | Placeholder summary | Covers |
|---|---|---|---|
| P3-S1 | Pure-model extraction and host tests | Extract screen-trapped logic into testable models with host suites: installer disk predicates, gallery album path ops, users name validation, system action label/value tables (recovery tail done in P1-S1). | D3 (models) |
| P3-S2 | Headless shell smoke harness | Boot the shell via S135 session mode / headless Weston and `playos session --screenshot`, capture and validate the 10-screen matrix in CI through `tools/smoke-session.py` (debug-screen selection; input injection unavailable). | D3 (harness) |
| P3-S3 | Asset compliance and size | Extend `check-license.sh` with per-directory asset license assertions (covers are original MIT placeholders after S154; Lucide icons are ISC), subset the 13 shipped TTFs to the used glyph set deterministically, and audit retained fallback assets. | D5 |
| P3-S4 | Suspend-safe time and long-run verification | Decide `CLOCK_BOOTTIME` vs `CLOCK_MONOTONIC` for elapsed timers across suspend, add a soak/perf-budget check, and record evidence. | D6 |
| P3-S5 | Localization readiness | Extract user-facing strings into a resource seam with English defaults, aligned with font glyph coverage from P3-S3. | D7 |

Detailed write-ups for each Phase 3 sprint: [`maturity-phase3.md`](maturity-phase3.md).
**P3-S1 is implemented (2027-01-02, `b66e69f`, pin `407eb6a`)** and **P3-S2 is implemented
(2027-01-02, `857926a`, pin `3830500`)** — evidence and parked checks in their write-ups.
**P3-S3 is implemented (2027-01-02, `806db3e`, pin `e8051ea`)**, **P3-S4 is implemented
(2027-01-02, `e7d93c5`, pin `0e2f660`)** and **P3-S5 is implemented (2027-01-02, `2b51adb`,
pin `4a69e82`)** — Phase 3 complete; evidence and parked checks in their write-ups.

### Phase 4 — Parked-item closure

Goal: close every parked item from Phases 1–3 — headless session coverage for remaining UI
states, ROG Ally device validation, remote CI green runs, input-injection navigation smoke,
and the localization follow-up. No new design scope.

| Sprint | Placeholder title | Placeholder summary | Covers |
|---|---|---|---|
| P4-S1 | Extended session smoke coverage | Extra debug-preset captures (appearance/gallery/time/profile/media/store sub-screens/installer/recovery/developer/account/trophies/leaderboard), reduce-motion captures via seeded profile settings, scripted session game launch/exit. | Session half of P1–P3 smoke items |
| P4-S2 | ROG Ally device validation lane | Deploy current build, run devd suites (`smoke`/game/bench), capture screenshots/streams, measure on-Ally scan timing, confirm/toast/reduce-motion states, real s2idle resume (human wake). | P1-S1/S2, P3-S4 device; device smoke items |
| P4-S3 | Remote CI verification and green runs | Fix GitHub Actions failures (missing `playos-init` checkout, missing `glslang-tools`, deps cache bump), watch pushed commits to green, record run URLs. | P1-S6, P3-S2..S5 remote CI |
| P4-S4 | Input injection and interactive navigation smoke | Dev-only scripted input hook (or uinput helper) + scripted flows (library launch/exit, settings, confirm holds, gallery, users, store sources); CI + `dev_input` on Ally. | P3-S2 navigation, P2-S4 matrix, interaction flows |
| P4-S5 | Localization follow-up and residual P4 closure | Extract the 31 allowlisted files, add Appearance `language` row, add non-English/partial locale tables, extend tests/docs; fold in OSK text-entry flows and the dev-v0.3.60 ARP-retry check. | P3-S5 parked items + residual P4 items |

Detailed write-ups for each Phase 4 sprint: [`maturity-phase4.md`](maturity-phase4.md).
**P4 status (2027-01-02):** **P4-S1 implemented** (`playos-shell` `5001ebb`, `playos-init`
`1bbab27`, pin `24cf13d`): extended 35-capture smoke, reduce-motion seeding + splash marker,
`--game` lifecycle flow (driver-sent LaunchGame + SIGUSR1 captures), and the playos-init
`TerminateGame` → `GameExited` fix; CI green (`Shell verify` run 53282966015,
`license-check` run 53282966072). **P4-S3 implemented, readiness re-verified** — shell
CI fixed and green through `5001ebb` (runs 53282966015/53282966072); scheduled device-test
failure traced to a stale `smoke.json` `min_fps: 5` vs the 1 fps idle shell, fixed in
`playos-tools` `912cbe2` (pin `cb4d1d7`) and confirmed green (run 53287282414). **P4-S2
implemented 2027-01-02 (device validation complete incl. real s2idle resume):** current `5001ebb` shell deployed on
the Ally (bind sha `3873ca6…`), doctor + smoke green, 25/25 static screens captured, input
flows (toast, sidebar, profile switch, recovery confirm + mid-hold gauge, game
launch/terminate lifecycle), reduce-motion via shell UI (boot splash skipped), timing/perf
recorded, device state restored. Real s2idle suspend/resume verified 2027-01-02 with human wake (audio-reopen fix in
`playos-samples` `8085cb4`; shell restart-behind-game fix in `playos-shell` `1205462`). Finding: `playos-devd` `config`/`config_set` read/write the raw settings root while
the shell uses the crc-wrapped `playos-store` payload, so `dev_config` profile keys are
ignored — follow-up fix in `playos-devd`. **P4-S4 implemented 2027-01-02** (`playos-shell`
`5e612e2`, pin `84b553b`): dev-only in-process scripted input (`src/input_script.[ch]`,
`PLAYOS_DEBUG_INPUT_SCRIPT`, 256-event array, no uinput), injection before the headless
no-gamepad guard, `screen -> <scene>` transition logs, idle-poll cap + deferred SIGUSR1
capture, `smoke-session.py --input-script/--seed-screenshot/--seed-game`, five flow scripts in
`tools/input-scripts/` (nav home/library/detail, settings appearance toggles, gallery
hold-confirm complete/cancel) and four CI smoke steps; `ctest` 43/43, flags 42, all local
headless flows pass. **P4-S5 implemented 2027-01-02** (`playos-shell` `d76a7a6`/`64d7af4`,
pin `97fcac5`): locale registry (`en` + partial `fr`), Appearance `Language` row, 40 audited
files with empty `tools/check-strings.allowlist` (172 literals migrated), fr seed/scripted
smoke steps green in CI run `53339094699`; OSK keypad edge latch in `playos-refdistro`
`0182474` + spec note `a2a21a9`, with Ally OSK flows (Users add/rename, Library search, Store
source add) and two s2idle ARP-retry runs on dev-v0.3.60 recorded in the sprint close-out.
**Phase 4 is complete.**
