# playos-shell — architecture

> **scope** internal structure, control flow, state ownership and seams of the shell process ·
> **last-verified** 2027-01-02 · **source of truth** `playos-shell/src/` + `include/` (read) ·
> **cost** ~2.8k tokens

The shell is one process, one thread, one event loop. After Sprints 68–73 it has one UI kit:
OpenXMB screens (`screen_users`, `screen_home`, `screen_library_view`,
`screen_network_view`, `screen_system_view`, `screen_settings`, `screen_store` family) render over
`xmb_ui`, with the `screen_splash` boot overlay drawn above the picker while
`s->splash.active`, while classic panels (`screen_gallery`, `screen_game_detail`,
`screen_about`, `screen_time`, `screen_recovery`, `screen_installer`) use `ui_chrome` +
`shell_background`. Both families share `shell_tokens.h` and `shell_theme`; the Stitch →
shell contract and `tools/check-screen-wiring.sh` enforce screen registration.

## Internal structure

`src/` + `include/` is 143 C/header files, ~41.4k lines (41369; all features included). Key seams:

- `shell_tokens.h` — the single token header: OpenXMB palette/design units (`XMB_*`, 1280×720
  reference with `u = H/720`), classic fractional layout/type roles (`UI_*`,
  `ui_font_scale`), and semantic `SHELL_COLOR_*`/`SHELL_SCRIM_ALPHA` values. `ui_tokens.h`,
  `xmb_tokens.h` and `login_design.h` are removed.
- `shell_theme.c/.h` — ordered palette/accent descriptor registry (`blue`, `dark`,
  `high-contrast`, `oled`, `midnight`; accents `auto`/fixed) plus `SHELL_THEME_SLOT_*`;
  Settings Appearance consumes descriptors directly.
- `shell_background.c/.h` — themed gradient/ribbons/glows for classic screens;
  `shell_background_static_draw` is the no-wave path for Recovery/Installer.
- `xmb_ui.c/.h` — OpenXMB backdrop/waves/glow/topbar kit.
- `ui_chrome.c/.h`, `layout_math.c/.h` — classic glass/focus/chip/header helpers, shared
  bar/hold-gauge/modal helpers (P2-S1: `ui_bar_draw`/`ui_hold_gauge_draw`/`ui_modal_begin`) and
  pure safe-area/hit-test/bar-fraction/modal-box geometry.
- `shell_hud.c` + `hud_model.c` — top status strip, shared OpenXMB brand/telemetry capsules and
  `hud_perf_name()`; `shell_icons.c` + `icon_registry.c` load icons with procedural fallbacks.
- `hold_confirm.c/.h` — pure hold-to-confirm timing model (`shell_hold_confirm_*`, P1-S5) for
  destructive/power confirms; `shell_screen_state.h/.c` — plain-C screen/input controller state embedded in
  `struct playos_shell` (`home`, `library_view`, `users`, `gallery`, `about`, `time`,
  `input`, `network`, `system_view`, `splash`) with reset hooks; Gallery GPU handles stay in its local
  resource cache. `json_util.c/.h` is the shared tolerant JSON reader.
- `docs/stitch-screen-contract.md` maps Stitch labels/tokens/components to shell;
  `tools/check-screen-wiring.sh` verifies every enum screen has prototypes, definitions,
  switches, PERF scene, debug route and state reset; `tools/check-test-flags.sh` verifies
  `-UNDEBUG`; `.github/workflows/shell-verify.yml` runs build/ctest/werror/sanitize in CI.
- `render_util.c` wraps primitive draws/fonts; existing direct Raylib calls are limited to
  texture/ring helpers in `screen_gallery.c`, `xmb_ui.c`, `screen_home.c`, `screen_users.c`,
  `shell_icons.c`, `screen_library*.c`, `cover_registry.c`, `main.c` thumbnail.
- `screen_library.c` loads installed-game manifests/icons/playtime/favorites/search;
  `library_live.c` + `library_model.c` + `cover_registry.c` provide the real Game Library
  provider over `/data/games` (S119). `store_backend.c` is the Store API seam (real
  `playos_store_*` + dev-only mock), `store_runtime.c` pumps worker events/queue/Library,
  `store_model.c` is the pure view/status/validation model, and `downloads.c`/`downloads_ui.c`
  own the shared persisted queue (S119 QUEUED/source/action/version); `store_icon_cache.c`/
  `store_icon_model.c` resolve S121 worker-cached catalog icons via `playos_store_icon_path`
  with cached → installed Library → Lucide fallback (cleared on refresh/init).
- `perf_stats.c/.h` computes rendered-frame windows and formats `PERF` lines with optional
  shell `scene` (S73); devd/CLI consume them.

Two UI families, one screen router:

```mermaid
graph TD
  LOOP[main.c event loop] --> USERS[screen_users.c OpenXMB login]
  LOOP --> SPLASH[screen_splash.c boot overlay] --> USERS
  LOOP --> HOME[screen_home.c OpenXMB Home]
  LOOP --> LIB[screen_library_view.c OpenXMB Library]
  LOOP --> NET[screen_network_view.c OpenXMB Network]
  LOOP --> SYS[screen_system_view.c OpenXMB System/Power]
  LOOP --> STORE[screen_store.c / detail / sources / downloads OpenXMB Store family]
  LOOP --> CLASSIC[classic panels: settings, gallery, detail, about, time, recovery, installer]
  HOME --> XMB[xmb_ui.c / xmb_tokens via shell_tokens.h]
  LIB --> XMB
  NET --> XMB
  SYS --> XMB
  CLASSIC --> CHROME[ui_chrome.c + shell_background.c + shell_tokens.h]
  XMB --> RUTIL[render_util.c -> Raylib -> rcore_playos.c]
  CHROME --> RUTIL
  HUD[shell_hud.c] --> RUTIL
```

## Control flow

One iteration of `main.c`:

```mermaid
graph TD
  WAKE[block in shell_wait_for_events poll] --> POLL[shell_input_poll: evdev decode]
  POLL --> GEST[reserved-button gestures: screenshot / overlay]
  GEST --> AUDIO[audio bootstrap + defaults + UI tones]
  AUDIO --> LIFE[lifecycle poll: PLAYOS_LIFECYCLE_FD]
  LIFE --> TRUST[trusted event poll: shell_poll_json]
  TRUST --> SUSP{suspended?}
  SUSP -->|no| UPDATE[screen_NAME_update]
  UPDATE --> BUSY{busy? input 0.6s, screen change 0.7s, toast, modals, update, active-screen animations}
  BUSY -->|no| IDLE[block in poll until idle tick / input, 1 fps ceiling]
  BUSY -->|yes| DRAW[screen_NAME_draw + HUD/status bar + toast/thumb]
  IDLE --> TIMING[timing + PERF/FPS log]
  DRAW --> SWAP[render_end_frame -> rcore_playos SwapScreenBuffer 60 Hz pacing]
  SWAP --> TIMING
```

- Idle/suspended block in `shell_wait_for_events()` (`poll()` on gamepad, reserved-key,
  inotify, lifecycle, shell-listener fds) until input or the 1 s idle tick; no busy loop.
- `busy` combines the input 0.6 s window, screen-change 0.7 s window, toast/flash, update
  flow, power/restart/installer modals, animation hooks **guarded by current screen**
  (`screen_home_busy` only on `SCREEN_HOME`, `screen_users_busy` only on `SCREEN_USERS`),
  and the Settings Input live diagnostic. Background phase advances only while busy and not
  `reduce_motion`. Motion easing goes through `shell_motion_enabled()`/`shell_motion_ease()`
  (P2-S3); Home/Media/Users are the only local easing sites and the boot splash is skipped
  under reduce-motion.
- `SwapScreenBuffer()` in `rcore_playos.c` opts into frame-callback pacing: request
  `wl_surface_frame` before swap, wait with `poll()` bounded by the absolute 60 Hz deadline,
  sleep remainder with `clock_nanosleep(TIMER_ABSTIME)`, advance by 1/60 s; overlay and
  installer keep the unpaced path. `SetTargetFPS(0)`.
- Dev instrumentation: with `/etc/playos/devd.enable`, rendered-frame intervals feed
  `perf_window_add`; each loop checks `shell_perf_scene(current_screen)` and on change calls
  `perf_window_reset()` before add/tick. Every emitted ≥5 s window has one scene value
  (`users`, `home`, `library`, `settings`, `gallery`, `game_detail`, `network`, `system`,
  `recovery`, `installer`, `about`, `time`); idle/suspended emit no intervals. Production
  images emit nothing.

## State machines / lifecycles

Every non-initial transition goes through `shell_switch_screen()` (sets
`previous_screen`/`current_screen`, owns the 0.7 s full-rate window, runs target `_enter`);
only early startup defaults write `previous/current` directly. Per-screen
enter/update/draw/hud_owns/busy/scene/topbar lookup lives in the P2-S4 registry
(`src/shell_screens.def` + `shell_screens.c`); `main.c` has no per-screen switch lists.
The process lifecycle is `shell_init()` → `shell_loop()` (with
`shell_handle_trusted_event()`) → `shell_shutdown()`; `main()` only wraps them (P2-S5).
Audio tones/capture preview live in `s->ui_audio`/`s->capture` runtime blocks; the settings
store context is `s->settings_ctx` (P2-S5).

```mermaid
stateDiagram-v2
  [*] --> USERS : boot picker
  USERS --> HOME : A sign in / create / guest
  HOME --> GAME_DETAIL : A on a game tile
  HOME --> LIBRARY : A on Library tile
  HOME --> GALLERY : Media nav pill
  HOME --> NETWORK : Network nav pill
  HOME --> SETTINGS : Settings nav pill (Settings → System & Updates opens SYSTEM;
                     the old Y Options shortcut was removed)
  SETTINGS --> SYSTEM : System & Updates card
  HOME --> USERS : B back to picker
  GAME_DETAIL --> HOME
  LIBRARY --> HOME
  GALLERY --> HOME
  NETWORK --> HOME
  SYSTEM --> HOME
  SETTINGS --> HOME
  HOME --> RECOVERY : PLAYOS_RECOVERY / recovery flow
  HOME --> INSTALLER : System -> Install PlayOS
  USERS --> [*] : switch/logout returns to picker
```

- `SCREEN_HOME` is just Home: tile carousel (Store placeholder, recent games, Library tile),
  hero metadata/quick cards, top nav Games/Media/Network/Settings; `home_model.c` builds the
  recent list. `home.nav` 0..3 selects top-nav pills; B preserves `tile`/`focus`/`nav` when
  returning from Library/Network/System.
- `SCREEN_LIBRARY` is the OpenXMB Game Library over `library_model` + `library_live` real
  provider; filters All/Installed/Demos via L1/R1, D-pad grid, A→Game Detail, B Home.
- `SCREEN_STORE`/`SCREEN_STORE_DETAIL`/`SCREEN_STORE_SOURCES`/`SCREEN_STORE_DOWNLOADS`
  (S119) browse the real S24 catalog, run Download & Install/Update/Play/Uninstall, manage
  sources via OSK and show the shared persisted queue; `shell_store_tick()` drains worker
  events and refreshes Library when installs complete.
- `SCREEN_NETWORK` uses the `screen_network.c` model (`s->network`, `net_*` API taking
  `struct playos_shell *`): connection card, AP/action list, OSK passphrase (`pass_ap`
  targets the selected AP), Y rescan, X disconnect, B Home.
- `SCREEN_SYSTEM` is a 13-row two-column System + Power grid (`screen_system.c` helpers,
  `system_view` cursor); modals from `screen_system_update_modal/draw_modal` own input while
  active.
- `SCREEN_SETTINGS` is the five-tab classic panel; **L1/R1 cycles tabs** (Display/Audio/Power/
  Input/Appearance), tab-specific D-pad/L-R/A edits; B Home. Home Performance quick card opens
  the Power tab.
- State ownership: screen controller structs live in `include/shell_screen_state.h`
  (`home`, `library_view`, `store`, `store_detail`, `store_sources`, `store_downloads`,
  `system_view`, `network`, `users`, `gallery`, `about`, `time`, `input`) with reset hooks in
  `shell_screen_state.c`; `screen_network.c` has no file-scope
  controller state; `screen_network_state_reset` restores scan sentinels (`-1`).

## External boundaries

- Wayland `WAYLAND_DISPLAY=playos-0`, `XDG_RUNTIME_DIR=/run/playos`; `libplayos` for system/
  storage/lifecycle/power/display/audio/OSK/logging; `libplayos-trusted` for shell events,
  launch/terminate, overlay, profiles, update/install.
- Direct evdev for gamepad/reserved/vendor keys (trusted exception): ROG Ally face-button
  swap, virtual pad preference by exact name `PlayOS Virtual Gamepad` (`TR`/`TL` = R1/L1).
- Files: `/EFI/playos/boot.json` (read), `/data/config/`, `/data/profiles/`,
  `/data/updates/`, screenshots under active profile; dev PERF to `/data/log/shell-stderr.log`.
- PERF contract: `playos-spec/src/performance-metrics.md`; devd parses scene (`devd_scene_valid`)
  and profile reports expose `summary.scenes`; `suites/shell-scenes.json` + baseline record
  Ally scene evidence (idle scenes truthfully ~1 fps; devd profile blocks concurrent input).
