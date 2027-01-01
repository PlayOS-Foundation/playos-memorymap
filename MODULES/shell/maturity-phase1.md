# playos-shell — Phase 1 sprint write-ups

> **scope** detailed write-ups for the seven Phase 1 (Wave 1) sprints of the shell maturity plan ·
> **last-verified** 2027-01-01 · **source of truth** `playos-shell/src/` + `include/` (read 2027-01-01), `playos-shell/tests/`, `playos-shell/CMakeLists.txt` ·
> **cost** ~4.7k tokens

Companion to [`maturity.md`](maturity.md) (review + phase/sprint plan). Every sprint below is a
**placeholder write-up**: it is not yet a `playos-spec/src/sprints/**` document and carries no
spec sprint number; the local ID (`P1-S<n>`) and task IDs (`P1-S<n>-T<k>`) are used until the
sprint is scheduled. Each write-up records the goal, the code evidence for the problem, work
packages, acceptance criteria and verification per the sprint template shape.

Phase 1 goal: stop render-thread stalls, close small correctness/validation gaps, restore
CI/test guard-rails, remove dead/no-op paths. Low risk, no architectural change; Phase 2 builds
on these cleanups.

---

## P1-S1 — Render-thread I/O sweep

**Goal:** remove file and device work from the render loop so frame time is not hostage to
`fopen`, `statvfs`, `mount` or `opendir`; keep every displayed value honest.

**Evidence:**
- `screen_recovery.c:237-278` — `recovery_draw_log_content()` opens, seeks and reads up to 8 KB
  of the log on **every drawn frame**; the equivalent tail-reader `recovery_log_tail()`
  (`:82-145`) exists but is never called.
- `screen_library_view.c:156-168,330` — `library_storage_text()` runs `statvfs(shell_data_dir())`
  inside `draw`; on failure it fabricates `"428 GB Free"` (`:166`).
- `screen_settings.c:333-354,378-410` — `settings_payload_on_device()` performs `mount()` and
  `umount()`; reached from `screen_system.c:309` on the Install PlayOS action.
- `screen_settings.c:243` — `settings_scan_update_bundle()` scans `/data/updates`; called from
  `screen_system.c:59` and `main.c:1897`.
- `screen_installer.c:137-175,259` — `installer_scan_disks()` scans `/sys/block` during
  `screen_installer_enter()`.
- Related (SHELL-05): `screen_storage.c:53-67` trusted query + `statvfs` on enter and 1 Hz
  poll; `screen_library.c:405-438` recursive size walk per installed game.

**Work packages:**
- **P1-S1-T1 Recovery log cache.** Load the log tail once on entering the content view into
  shell-owned state (reuse `recovery_log_tail` or a `recovery_log_load`); draw renders cached
  lines. Set `recovery_log_content = 1` only after a successful load.
- **P1-S1-T2 Library free-space cache.** Cache the formatted free-space string in
  `shell_library_view_state`, refresh on enter and on a bounded timer; failure text is
  `"Storage unavailable"`, never a fabricated number.
- **P1-S1-T3 Settings/System probes off the render thread.** Compute update-bundle and
  install-payload presence asynchronously (small worker with polled result, or reuse init
  status); the Install PlayOS action never calls `mount()` on the UI thread.
- **P1-S1-T4 Installer disk scan.** Move `installer_scan_disks()` out of `screen_installer_enter`
  (background probe plus loading state, or scan with debounce after entry) — SHELL-05.
- **P1-S1-T5 Blocking-call audit.** Inventory remaining blocking syscalls in `*_draw`/`*_enter`
  paths (`screen_storage.c`, `screen_library.c` size walk) and move or bound them; record
  allowed exceptions in the module page.

**Acceptance criteria:**
- [ ] No `fopen`/`fread`/`statvfs`/`mount`/`umount`/`opendir("/sys/…")`/`opendir("/data/…")`
      executes from any `*_draw()` function (grep audit; exceptions listed and justified).
- [ ] Recovery log content matches today's output and refreshes on re-entry; the file is read
      once per view open.
- [ ] Library footer shows real free space without per-frame `statvfs`; failure shows
      "Storage unavailable".
- [ ] Update-bundle / install-payload / installer-disk states are unchanged but computed off
      the render thread; no input stall opening System/Install.
- [ ] `ctest` 32/32, `check-screen-wiring.sh` green, zero new warnings.

**Verification:** host tests for any extracted pure helpers (size formatting, log tail buffer);
session/device run with `PLAYOS_DEBUG_SCREEN=recovery|library|system|installer` plus PERF/entry
stall evidence.

**Out of scope:** redesigning installer/update flows; trusted IPC contract changes; thread
framework beyond a minimal polled worker.

---

## P1-S2 — Input, signal and profile-id hardening

**Goal:** remove long-session edge hazards (suspend/resume udev churn, signal-path logging,
unvalidated profile ids) without changing happy-path behaviour.

**Evidence:**
- `main.c:402-409` — `handle_signal()` calls `PLAYOS_LOG_I()` inside the signal handler
  (not async-signal-safe).
- `input.c:1213-1219` — on `ENODEV`/`EBADF`/`EIO`, `shell_input_drain_fd()` closes/reopens only
  the gamepad fd; reserved (home/vendor/volume) and touch fds are never reopened after udev
  recreates the node (s2idle).
- `input.c:389` — `shell_input_open_reserved_nodes()` resets `reserved_fd_count = 0` without
  closing previously opened fds (leak on re-init).
- `input.c:375-383` — the comment claims each node is opened "exactly once"; the code only
  excludes the gamepad and opens every other match (two "Asus Keyboard" nodes both open).
- `screen_users.c:209-218` — `settings_set_profile(id)` validates and falls back to `default`
  (`settings.c:70,1026`), yet `s->profile_id` and `PLAYOS_PROFILE_ID` are set from raw `id`.

**Work packages:**
- **P1-S2-T1 Signal safety.** `handle_signal` sets only `sig_atomic_t` state (flag + signal
  number); the loop logs and exits after observing it. Audit the screenshot handler similarly.
- **P1-S2-T2 fd recovery.** Reopen reserved and touch fds on `ENODEV`/`EBADF`/`EIO` (re-run
  reserved-node discovery or per-fd reopen); close old fds before clearing
  `reserved_fd_count`.
- **P1-S2-T3 Reserved-node dedup.** Store the device path per `shell_reserved_fd` and skip
  duplicates; make the comment and behaviour agree.
- **P1-S2-T4 Canonical profile id.** Validate once in `users_sign_in` and derive
  `s->profile_id`/`PLAYOS_PROFILE_ID` from the accepted id (read back from `settings`), never
  from the raw input.
- **P1-S2-T5 Tests.** Host test for profile-id canonicalisation and for any extracted
  reserved-fd table helper (dedup/close).

**Acceptance criteria:**
- [ ] No non-async-signal-safe call inside a signal handler.
- [ ] Reserved and touch fds recover after device recreation (simulated/host test plus
      resume evidence); re-running reserved discovery leaks no fd.
- [ ] Reserved nodes are opened once per device path.
- [ ] An invalid profile id can never reach `s->profile_id` or `PLAYOS_PROFILE_ID`; the
      canonical `default` is used (host-tested).
- [ ] `ctest` 32/32, wiring green, zero new warnings.

**Verification:** host tests above; optional device s2idle-resume evidence (volume/home/touch
still work after wake).

---

## P1-S3 — Theme and shader correctness

**Goal:** make the accent/palette preview match what is rendered, and remove shader edge-case
faults and leaks.

**Evidence:**
- `shell_theme.c:177-196` — `xmb_refresh_colors()` applies the high-contrast accent lift
  (`*0.60+0.40`) to accent tokens; `shell_accent_rgb()` (`:326-330`) reapplies the same lift on
  its own path, so the two colour sources can disagree.
- `shell_theme.c:212-214` — `focus_r/g/b` come from the palette's `focus_*` and ignore the
  chosen accent.
- `render_util.c:646` — gradient shader divides by `(gradientRange.y - gradientRange.x)`, which
  can be zero/near-zero at small font sizes; `:663-666` sets `s_gradient_ready = true` without
  validating that the uniform locations resolved (`-1`).
- `render_util.c:166-202` — SDF init sets `s_sdf_shader.id = 0` on the missing-uniform path
  without calling `UnloadShader`.

**Work packages:**
- **P1-S3-T1 One accent helper.** Factor the high-contrast lift into a single helper (or
  precompute once in `xmb_refresh_colors`) used by tokens and `shell_accent_rgb`, so slot and
  token colours match for every palette×accent.
- **P1-S3-T2 Focus rule.** Decide and implement the focus-ring rule (accent-derived or
  documented palette value) consistently for `xmb` and `classic` tokens; extend
  `tests/test_theme.c` to assert all palette×accent combinations.
- **P1-S3-T3 Gradient guards.** Guard zero/negative range in the shader and CPU side; validate
  all gradient uniform locations and set `s_gradient_ready` only when they are valid; keep the
  solid fallback path.
- **P1-S3-T4 SDF cleanup.** `UnloadShader` on failed SDF init; ensure `s_sdf_ready` stays
  false and the raylib fallback is used.
- **P1-S3-T5 Tests.** Extend `test_theme` for accent/focus/high-contrast equality; add a small
  pure test for the gradient-range clamp helper.

**Acceptance criteria:**
- [ ] `shell_accent_rgb(slot)` equals the corresponding token colour for every palette×accent
      (host-tested).
- [ ] Focus ring colour follows the documented rule for every palette×accent; Settings
      Appearance preview matches the rendered UI (host test + screenshot evidence).
- [ ] Gradient shader cannot divide by zero; missing uniforms fall back to solid rendering.
- [ ] SDF shader is released on the failed-uniform path.
- [ ] `ctest` 32/32, zero warnings.

---

## P1-S4 — Dead-code and hint-plumbing cleanup

**Goal:** remove dead production-unreferenced code and settle the key-hint UX in one direction
(restore a shared hint row or delete the no-op plumbing).

**Evidence:**
- Dead reset hooks: `shell_home_state_reset`, `shell_library_view_state_reset`,
  `shell_time_state_reset`, `shell_media_state_reset`, `shell_profile_state_reset`
  (`shell_screen_state.c:13,20,99,106,113`) have no production caller: the first three are
  referenced only by `tests/test_shell_state.c`, and `shell_media_state_reset` /
  `shell_profile_state_reset` have no caller at all. Screens reset inline: `screen_home.c:349-388`,
  `screen_library_view.c:47-54`, `screen_time.c:123-132`, `screen_media.c:419-428`,
  `screen_profile.c:102-114`.
- Dead `hud_model_build` (`hud_model.c:70`, `hud_model.h:68`): only `tests/test_hud_model.c`
  calls it; `shell_hud.c` draws via `shell_bar_draw_status` only.
- Hint no-ops: `ui_hint_bar_draw` / `ui_hint_row_draw` (`ui_chrome.c:109-125`) draw nothing yet
  are called from `screen_installer.c` (6), `screen_gallery.c` (5), `screen_recovery.c` (4),
  `screen_time.c` (3), `screen_storage.c` (1), `screen_game_detail.c` (1),
  `screen_about.c` (1). `xmb_draw_hint_row`/`xmb_draw_home_footer` (`xmb_ui.c:458-477`) are
  also no-ops. `docs/stitch-screen-contract.md:15` still lists the unused reset hooks.

**Work packages:**
- **P1-S4-T1 Reset hooks.** For each dead hook: wire it into the screen's enter/leave path
  (where inline resets duplicate or miss state) or delete it plus test/doc references. Keep
  intentional cross-navigation state (Home tile/focus/nav) intact — verify semantics per screen.
- **P1-S4-T2 hud_model.** Delete `hud_model_build` and its test if the wordmark/clock cluster
  is retired, or wire it into `shell_hud.c`; leave no unused API.
- **P1-S4-T3 Hint decision.** Either (a) restore one shared compact hint row used by
  `ui_hint_bar_draw`/`xmb_draw_hint_row`/`xmb_draw_home_footer`, making the existing call
  sites visible, or (b) delete the no-op functions and every hint array/call site. Record the
  decision; no half-state.
- **P1-S4-T4 Docs/tests sync.** Update `docs/stitch-screen-contract.md` reset column,
  `tests/test_shell_state.c`, `test_hud_model.c`, and the shell `AGENTS.md`/memory-map mentions.

**Acceptance criteria:**
- [ ] No production-unreferenced reset/hud/hint functions remain, or each is wired and called.
- [ ] `docs/stitch-screen-contract.md` matches the code's reset mechanism.
- [ ] The hint decision is applied at all listed call sites; no screen builds hint arrays that
      never render.
- [ ] `ctest` 32/32, wiring green, zero warnings.

**Risk:** converting inline resets to shared hooks can drop preserved state across
back-navigation (Home preserves `tile`/`focus`/`nav`); per-screen intent must be verified.

---

## P1-S5 — Confirm and toast consistency

**Goal:** one destructive-confirm gesture policy and one toast system across the shell.

**Evidence:**
- Hold-confirm duplication: installer `INSTALLER_HOLD_SECONDS 3.0` (`screen_installer.c:34`,
  logic `:301-358`); recovery 1.5 s hold (`screen_recovery.c:384-408`); power reboot/power-off
  confirms on a single A press (`screen_system.c:412-428`); gallery delete confirms on tap A
  (`screen_gallery.c:783-785`, hints "A Delete / B Cancel").
- Two local toast systems duplicate the shared one: `screen_gallery.c:59-64` (`show_message`
  writing `gallery.message`/`message_until`, drawn `:980-994`) and `screen_users.c:134-139`
  (`show_message` writing `users.message`/`message_until`), alongside `shell_toast_push`/
  `shell_set_toast` (`main.c:842-853`).

**Work packages:**
- **P1-S5-T1 Pure confirm model.** Add `shell_hold_confirm` (state + `begin/update/progress/
  fired/cancel` around `elapsed_time`), unit-tested; single threshold constant. Document the
  policy for destructive actions and note any deliberate tap-confirm exception.
- **P1-S5-T2 Adopt in screens.** Replace the inline installer/recovery hold logic; convert
  power reboot/off and gallery delete to the shared confirm (or record an explicit exception);
  align UI hints.
- **P1-S5-T3 One toast.** Migrate gallery/users `show_message` to
  `shell_toast_push`/`shell_set_toast`; remove the duplicate `message`/`message_until` fields
  and draw paths once unused.
- **P1-S5-T4 Tests.** New host test for the confirm model (timing, progress, fire on threshold,
  cancel on release); update state tests if fields change.

**Acceptance criteria:**
- [ ] One hold-confirm implementation/threshold is used by every destructive confirm, with a
      short action→confirm-type table in the doc/PR.
- [ ] Gallery and Users use the shared toast; no duplicate message rendering paths remain.
- [ ] Host test covers confirm progress/fire/cancel.
- [ ] `ctest` 32/32, wiring green, zero warnings.

---

## P1-S6 — CI and CMake test ergonomics

**Goal:** put build/test guard-rails into automation and make adding a test one correct step.

**Evidence:**
- No `.github/` in `playos-shell`; `CONTRIBUTING.md` claims `-Werror` in CI and "all CI layers
  1–5 must pass before merge".
- `CMakeLists.txt:331-333` — flags are `-Wall -Wextra -Wno-unused-parameter`; no `-Werror`, no
  sanitizer option.
- Test registration repeats source lists per test (`CMakeLists.txt:353-673`, 32 `add_test()`
  entries; e.g. `test_theme` enumerates `src/settings.c src/gallery_scan.c src/screen_gallery.c
  …`).
- `CMakeLists.txt:677-681` — the `-UNDEBUG` loop hardcodes 26 of the 32 test names, so the
  other registered tests (`test_downloads`, `test_screen_wiring`, `test_shell_paths`,
  `test_store_icons`, `test_store_model`, `test_transition`) silently skip the assert-enabled
  rebuild.
- `screen_wiring` test (`CMakeLists.txt:584`) runs `tools/check-screen-wiring.sh`.

**Work packages:**
- **P1-S6-T1 CI workflow.** Add `.github/workflows/shell-verify.yml` (push/PR): configure with
  `-DBUILD_TESTS=ON`, build, `ctest --output-on-failure`, run `tools/check-screen-wiring.sh`;
  add an optional `-Werror` (and ASan/UBSan) job once cleanup allows, or amend
  `CONTRIBUTING.md` to the true policy.
- **P1-S6-T2 `add_shell_test()` helper.** One CMake function owning executable, includes,
  compile defs/options (`-Wall -Wextra -UNDEBUG`), `add_test`, and a registered-names list;
  migrate all 32 tests and delete the hardcoded foreach.
- **P1-S6-T3 Assert-guard check.** Verify the helper applies `-UNDEBUG` to every registered
  test (e.g. a check script/count assertion), and add a tiny self-test that fails an assert
  when misconfigured.
- **P1-S6-T4 Optional sanitizer/coverage knobs.** Add `-DPLAYOS_BUILD_SANITIZERS=ON` (ASan+UBSan
  on host tests) documented in CONTRIBUTING; keep default build unchanged.

**Acceptance criteria:**
- [ ] CI runs configure → build → ctest → wiring check on push/PR and is green on current HEAD.
- [ ] `-Werror` job exists or `CONTRIBUTING.md` no longer claims it.
- [ ] Adding a host test = one `add_shell_test()` call; `-UNDEBUG` applies automatically to all
      registered tests (verified by count or script).
- [ ] 32/32 suites pass locally and in CI.

---

## P1-S7 — Documentation truth pass

**Goal:** make every doc claim about the shell (screens, suites, paths, metadata rule) match the
tree, and resolve the runtime-metadata-read contract conflict.

**Evidence:**
- `README.md` lists 5 screens (Library default, Launching, System Update…) and "Start opens
  settings"; the shell has 24 enum screens (Home/Users/Library/Store family/Network/System/
  Settings/…). Its spec link points at `playos-spec/playos-shell-spec.md`, not
  `playos-spec/src/playos-shell-spec.md`.
- `AGENTS.md:6` says "ctest 31/31"; `:207` says "30 suites"; actual registration is 32
  `add_test()` / 32 suites.
- `playos-memorymap/MODULES/shell/index.md` says "28 host suites"; `devquality.md` says "21
  suites" / "28" — actual 32.
- `AGENTS.md:354`: "Do not read from the filesystem for game metadata at runtime — metadata is
  cached by `playos-init` at boot and served via IPC." This contradicts
  `playos-spec/src/playos-shell-spec.md:167-180` (Game Discovery mandates scanning
  `playos_storage_get_games_root()` for `manifest.json`) and the code
  (`screen_library.c:313`, `library_live.c`).
- Stale references in `docs/stitch-screen-contract.md` (reset column etc.) are synced in
  P1-S4.

**Work packages:**
- **P1-S7-T1 README.** Replace the screen/navigation tables with the current screen map (or
  link to AGENTS/memory-map); fix the spec URL; document `-DBUILD_TESTS=ON` and dependencies.
- **P1-S7-T2 AGENTS.** Fix suite counts (derive from CMake), remove/replace stale statements,
  and rewrite the "What NOT to Do" metadata bullet to match the spec's Game Discovery wording
  (or, if policy changed, update the spec first — spec is source of truth).
- **P1-S7-T3 Memory-map counts.** Update `MODULES/shell/index.md`/`devquality.md` suite and
  screen counts and refresh `last-verified`.
- **P1-S7-T4 Consistency sweep.** Cross-check screen counts/status in
  `docs/stitch-screen-contract.md` and `tools/check-screen-wiring.sh` output; fix broken links;
  re-run `playos-memorymap/tools/check-map.sh`.

**Acceptance criteria:**
- [ ] Every claim about screens/tests/paths in README, AGENTS and the shell memory-map matches
      `ctest`/`rg`/`wc` output.
- [ ] The metadata-read rule is stated once and consistently across AGENTS, memory-map and the
      shell spec.
- [ ] `tools/check-screen-wiring.sh` passes and reports the documented screen count;
      `check-map.sh` reports no new failures.
- [ ] No broken relative links in README/AGENTS/docs.
