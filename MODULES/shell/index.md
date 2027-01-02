# playos-shell — controller-first UI

> **module** `playos-shell` · **install** `/usr/bin/playos-shell` + `/usr/share/playos-shell/assets` ·
> **language** C99 + CMake, links vendored Raylib 6.0 (`libraylib.so.600`) + `libplayos` ·
> **runs as** root (trusted Wayland client) · **last-verified** 2027-01-02 ·
> **contract** ADR-0006, ADR-0007, ADR-0013, ADR-0014,
> `playos-spec/src/playos-shell-spec.md` · **cost** ~4.5k tokens

## What it is

The console UI. Normal boot shows the PS5-style boot splash overlay first (`screen_splash.c`,
1.8 s hold + 0.55 s cross-fade over the already-prepared picker; A skips; debug-screen/recovery
skip it), then lands on the OpenXMB PS5 user picker (`SCREEN_USERS`); sign-in switches to OpenXMB Home (`SCREEN_HOME` — Store tile opening `SCREEN_STORE`, recent games, Library tile,
top nav Games/Media/Network/Settings, quick cards). Explicit screens cover Game Library
(`SCREEN_LIBRARY`, real `/data/games` provider), Network (`SCREEN_NETWORK`, Wi-Fi model/OSK), Store
family (`SCREEN_STORE`/`SCREEN_STORE_DETAIL`/`SCREEN_STORE_SOURCES`/`SCREEN_STORE_DOWNLOADS`),
System + Power (`SCREEN_SYSTEM`), Settings (five tabs, L1/R1 cycles tabs), Game Detail,
Gallery + albums, About, Date & Time, Recovery and Installer. The shell never exits across a
game transition — init spawns it once and restarts it only if it crashes.

Rendering is Raylib 6.0 through the custom PlayOS Wayland/EGL backend
(`external/raylib/src/platforms/rcore_playos.c`), with frame-callback 60 Hz pacing. The shell
has no LVGL layer since Sprint 28/ADR-0014 (`playos-lvgl` serves only the overlay OSK).
Current tree: 158 C/header files, ~42.5k lines (42536) in `src/` + `include/`, 42 host test suites,
fonts (96-codepoint subset TTFs generated from `tools/fonts/full/`), icons and library covers under
`assets/` (plus retained `assets/media_bar/icons/` fallback).

## Boundaries

- **Owns:** every screen and its input navigation, the OpenXMB visual kit (`xmb_ui`)
  and classic chrome (`ui_chrome`/`shell_background`), `shell_tokens.h` /
  `shell_theme` tokens and palettes, the in-process audio handoff (ADR-0007), screenshots
  (wlr-screencopy), install front-end, shell recovery mode, and dev-image PERF telemetry.
- **Must never:** talk to the control socket directly (use `libplayos`), exit on its own,
  block while a game runs, reintroduce LVGL into the shell, or put another UI toolkit in
  front of Raylib (ADR-0006). Direct evdev is the documented exception: the shell is trusted
  and needs reserved SYSTEM/QUICK_MENU/volume keys that `libplayos` input strips.
- **Does not own:** compositing (compositor), process spawning (init), the game-facing API
  (`libplayos`), or the installer engine (`libplayos-install` + worker).

## Where it sits

```mermaid
graph LR
  INIT[init] -->|spawns| SHELL[shell]
  SHELL -->|Wayland client| COMP[compositor]
  SHELL -->|libplayos| API[platform-api]
  SHELL -->|libplayos-trusted| RUNTIME[runtime]
  SHELL -->|control.sock via runtime| INIT
  SHELL -->|direct evdev| INPUT[(/dev/input)]
  SHELL -->|wlr-screencopy| COMP
  SHELL -.->|PERF scene records / dev loop| DEVD[playos-devd / playos-dev]
```

## Entry points

- `src/main.c` — `shell_init()` (zero state/runtime blocks, load settings, init evdev,
  `InitWindow()` through the PlayOS backend, enable frame pacing
  (`platform_playos_set_frame_pacing(1, 60.0); SetTargetFPS(0)`), register trusted shell
  listener), `shell_loop()` (event loop + `shell_handle_trusted_event()`), `shell_shutdown()`;
  `main()` is a thin wrapper.
- `src/main.c` `shell_wait_for_events()` — blocking `poll()` on gamepad/reserved-key,
  inotify, lifecycle and shell-listener fds; used for idle waits and while suspended.
- `src/input.c` — `shell_input_init()` (gamepad, reserved-button nodes, inotify hotplug) and
  `shell_input_poll()` (standard + reserved buttons/axes/calibration).
- `src/main.c` `shell_switch_screen()` — sole non-initial screen transition, owns the 0.7 s
  full-rate window and calls target `screen_*_enter`.
- `external/raylib/src/platforms/rcore_playos.c` — `SwapScreenBuffer()` frame-callback pacing,
  MSAA/EGL fallback, `platform_playos_set_frame_pacing()` and `platform_playos_flush()`.

## Key files

| Path | Role |
|---|---|
| `src/main.c` | entry, event loop/pacing, audio handoff, screenshots, trusted events, boot slot, playtime, PERF/FPS records |
| `include/shell.h` | `struct playos_shell`, `enum playos_screen`, tuning constants, shared declarations |
| `include/shell_screen_state.h` + `src/shell_screen_state.c` | owned plain-C screen/input state + reset hooks (S70/S71) |
| `src/shell_tokens.h` | single token header: `XMB_*` palette/design units, `UI_*` classic fractions, semantic colours |
| `src/shell_theme.c/.h` | ordered palette/accent descriptor registry + `SHELL_THEME_SLOT_*` |
| `src/shell_background.c/.h` | classic gradient/ribbon background + static no-wave backdrop |
| `src/xmb_ui.c/.h` | OpenXMB backdrop/waves/glow/topbar kit |
| `src/ui_chrome.c/.h`, `layout_math.c/.h` | classic glass/focus/chip/header helpers, shared bars/modals (`ui_bar_draw`/`ui_hold_gauge_draw`/`ui_modal_begin`), pure layout math |
| `src/screen_users.c` | OpenXMB login picker carousel, add/manage/recolour/delete profiles, OSK entry, power menu |
| `src/screen_splash.c` | PS5-style boot splash overlay: OpenXMB backdrop, ribbons/particles, SVG logo cache, hint, 1.8 s hold + 0.55 s fade, A skip; skipped under reduce-motion |
| `src/screen_store.c` + `screen_store_detail.c` + `screen_store_sources.c` + `screen_store_downloads.c` | OpenXMB Store family: real S24 catalog/detail/sources/downloads over `playos_store_*` (S119); S121 real cached catalog icons with Library/Lucide fallback (`store_icon_cache.c`/`store_icon_model.c`) |
| `src/screen_settings.c` | Five-tab Settings (Display/Audio/Power/Input/Appearance) in OpenXMB Kit; L1/R1 tabs, theme/accent/toggles/persistence preserved |
| `src/screen_home.c` + `home_model.c` | OpenXMB Home carousel/hero/quick cards, recent list model |
| `src/screen_library_view.c` + `library_model.c` + `library_live.c` + `cover_registry.c` | OpenXMB Game Library, real `/data/games` provider and cover cache (S119) |
| `src/store_model.c` + `store_backend.c` + `store_runtime.c` + `store_ui.c` + `downloads.c` + `downloads_ui.c` + `store_icon_cache.c` + `store_icon_model.c` | pure Store/queue models, real+mock API seam, worker tick/queue pump, shared Store/Downloads UI (S119), cached Store icon texture cache/fallback (S121) |
| `src/screen_network.c` + `screen_network_view.c` | Wi-Fi model/actions/OSK (`s->network`, `net_*` API) and OpenXMB Network screen |
| `src/screen_system.c` + `screen_system_view.c` | System/Power actions, labels/values, shared modals and OpenXMB 13-row grid |
| `src/screen_library.c` | installed-game loader: scans `/data/games`, validates manifests, icons, playtime/favorites/search helpers |
| `src/screen_settings.c`, `screen_gallery.c`, `screen_game_detail.c`, `screen_about.c`, `screen_time.c`, `screen_recovery.c`, `screen_installer.c` | classic screens (enter/update/draw; Recovery/Installer static backdrop) |
| `src/shell_hud.c`, `shell_icons.c`, `icon_registry.c`, `hud_model.c` | top HUD + icons + perf-profile name helper (`hud_perf_name`) |
| `src/json_util.c/.h`, `perf_stats.c/.h`, `update_flow.c`, `settings.c`, `gallery_scan.c` (incl. P3-S1 path helpers), `library_view.c`, `timezone.c`, `gamepad_db.c`, `screencopy.c` | shared/tested helpers and hardware boundaries |
| `src/shell_probe.c/.h`, `src/shell_probes.c`, `src/io_util.c/.h` | P1-S1 one-shot async probe worker + update-bundle / install-payload / installer-disk jobs and pure tail-parse / free-space / bundle-version helpers |
| `src/fd_table.c/.h` | P1-S2 path-keyed reserved-evdev fd table (dedup / close-all) |
| `src/render_math.c/.h` | P1-S3 pure gradient-span / uniform-validation shader helpers |
| `src/hold_confirm.c/.h` | P1-S5 pure hold-to-confirm timing model (`shell_hold_confirm_*`) |
| `src/motion.c/.h` | P2-S3 pure reduce-motion easing helper (`shell_motion_ease`); `shell_motion_enabled()` in `include/shell.h` |
| `src/time_policy.c/.h` | P3-S4 pure suspend/resume clock helper (`shell_resume_suspend_seconds`, BOOTTIME−MONOTONIC threshold > 1.0 s) |
| `src/shell_strings.c/.h` | P3-S5 localization seam (`SHELL_STRINGS` X-macro table, `shell_str*`, locale validate/fallback, dev pseudo-locale) |
| `src/shell_font_codepoints.h` | generated 291-codepoint table (from `tools/font-codepoints.txt` by `tools/subset-fonts.sh`), loaded by `load_first_font()` |
| `src/shell_screens.c/.h` + `shell_screens.def` | P2-S4 single screen descriptor registry (one `SHELL_SCREEN` row per enum screen + plain debug aliases) and lookup dispatch (`shell_screen_*`) |
| `src/installer_model.c/.h`, `user_name.c/.h`, `system_model.c/.h` | P3-S1 pure installer disk filter/label rules, profile name trim/validation and System/Power item labels/values |
| `assets/` | subset TTFs (Inter, Space Grotesk, PlayOS Sans/Mono, Ubuntu derivative PlayOS, Space Mono; `assets/fonts/README`), XMB icons + boot logo SVG (`assets/xmb/boot/playos-logo.svg`) + 12 original library covers, README/LICENSE files |
| `docs/stitch-screen-contract.md`, `tools/check-screen-wiring.sh`, `tools/check-strings.sh` + `tools/check-strings.allowlist`, `tools/check-test-flags.sh`, `tools/session_harness.py`, `tools/smoke-session.py` (+ `--resume-sim`), `tools/soak-session.py`, `tools/subset-fonts.sh` + `tools/font-codepoints.txt` + `tools/fonts/full/`, `.github/workflows/{shell-verify,license}.yml` | Stitch ↔ shell naming/token/component contract, screen skeleton/gap register, 24-screen wiring guard (ctest `screen_wiring`), `-UNDEBUG` audit, headless Weston smoke/soak harnesses (P3-S2/P3-S4), deterministic font subsetting + license gate (P3-S3) and CI (verify/werror/sanitize/smoke + license) |
| `protocols/playos-v1.xml` | mirror of the canonical XML in `playos-runtime` |

## Interfaces

**Exposes** — the binary and assets only. As a Wayland client it binds
`playos_manager_v1`, calls `register_shell`, and uses `wlr-screencopy` for output captures.

**Consumes**

- Wayland (`WAYLAND_DISPLAY=playos-0`, `XDG_RUNTIME_DIR=/run/playos`), set by init.
- `libplayos`: system, storage, lifecycle (`PLAYOS_LIFECYCLE_FD`), power, display, audio,
  text-entry (OSK), logging.
- `libplayos-trusted`: `register_shell`, persistent event stream
  (`playos_trusted_shell_poll_json`), `launch_game`, `terminate_game`, `show_overlay`,
  `set_active_profile`, `query_status`, update/install operations.
- Direct evdev `/dev/input/event*` (gamepad + reserved/vendor nodes), the sanctioned exception.
- Files: `/EFI/playos/boot.json` (read), `/data/config/`, `/data/profiles/`, `/data/updates/`,
  screenshots under the active profile; dev-image PERF lines go to stderr
  (`/data/log/shell-stderr.log`).
- Dev Companion: `/etc/playos/devd.enable` gates structured `PERF {...}` records and FPS lines
  consumed by `playos-dev profile/monitor/bench`; `playos-dev deploy/hotswap` restarts the
  shell through `playos-devd`.

## Build, test, run

```sh
# libplayos + trusted IPC runtime must be discoverable first
cmake -B build -DBUILD_TESTS=ON -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build -j$(nproc)
ctest --test-dir build --output-on-failure     # 42/42 host suites
bash tools/check-screen-wiring.sh && bash tools/check-strings.sh
bash tools/check-test-flags.sh build/compile_commands.json
bash tools/check-license.sh && bash tools/subset-fonts.sh --check
# headless shell smoke (P3-S2; needs host session payload + weston; parks if missing)
python3 tools/smoke-session.py --playos ../playos-tools/sdk/bin/playos \
     --sdk-root ../playos-tools/sdk --out smoke-artifacts
python3 tools/smoke-session.py --screens home --resume-sim 30 --out smoke-artifacts/resume
PLAYOS_PSEUDO_LOCALE=1 python3 tools/smoke-session.py --screens about --out smoke-artifacts/pseudo
python3 tools/soak-session.py --duration 120 --out soak-artifacts \
     --playos ../playos-tools/sdk/bin/playos --sdk-root ../playos-tools/sdk
# target package (ROG Ally rootfs)
make -C ../playos-refdistro/buildroot BR2_EXTERNAL=../playos-refdistro/br2-external \
     O=../playos-refdistro/output/ally playos-shell
# dev deploy + hot-swap (rebuild/bind libraylib if rcore_playos ABI changed)
python3 ../playos-tools/tools/playos-dev/playos_dev.py --host <ally> deploy \
     ../playos-refdistro/output/ally/target/usr/bin/playos-shell \
     --assets ../playos-refdistro/output/ally/target/usr/share/playos-shell/assets
```

Host suites (42): `library_view theme timezone settings gallery update_flow transition downloads
store_model store_icons shader_compat layout_math library_model shell_paths shell_probe
fd_table render_math hold_confirm motion time_policy strings screen_registry installer_model
user_name system_model storage_model json_util shell_state home_model hud_model icons sdf_math
svg screen_wiring dev_model bt_model settings_hub cloud_models cloud_data cloud_worker
perf_stats account_qr`. Verification on device: [`../../RECIPES/05-verify-on-ally.md`](../../RECIPES/05-verify-on-ally.md);
debug screens via `PLAYOS_DEBUG_SCREEN=<name>` (dev file `/data/config/shell-debug-screen`).

## State and invariants

Screen/input state lives in owned structs embedded in `struct playos_shell` (`home`,
`library_view`, `system_view`, `network`, `users`, `gallery`, `about`, `time`, `input`) with
reset hooks; Gallery GPU handles stay in a local resource cache. Render policy constants live
in `include/shell.h`.

1. Never `exit()` except on unrecoverable init failure — init supervises it (5-restart limit
   in 30 s, then the shell stays down until reboot).
2. **B is always back, A is always select**; controller-only navigation.
3. No direct control-socket access: go through `libplayos`; evdev is the documented exception.
4. One audio owner (ADR-0007): release the PCM when a game starts, re-acquire on exit/crash.
5. **60 Hz render target; idle settles at 1 fps** with zero polling — the loop blocks in
   `poll()` between draws and while suspended behind a game; idle/suspended shell CPU is 0%.
   Busy animation hooks are scoped to their active screen (S73 review fix).
6. Every screen implements `screen_NAME_enter/update/draw`; OpenXMB screens that draw their
   own top chrome expose `screen_NAME_hud_owns()`.
7. Trusted registration must not open a second IPC connection before `QueryStatus` — the
   single-connection server deadlocks on the unused fd.
8. Frame pacing is opt-in; do not call `SetTargetFPS(60)` together with
   `platform_playos_set_frame_pacing()` (double sleep). Overlay/installer keep the unpaced
   swap path.
9. Settings tabs cycle with L1/R1; Network OSK stores the target AP in `pass_ap`; System
   modal owns input while visible.
10. **Render-thread I/O (P1-S1):** `*_draw()` performs no file/device I/O. Update-bundle,
    install-payload and installer-disk probes run as async `shell_probe` jobs
    (`src/shell_probes.c`, results applied in `shell_probes_tick()` with a generation
    guard); Recovery log content is loaded once on entering the view; Library and Settings
    storage lines are cached with a 5 s refresh (`"Storage unavailable"` /
    `"Storage overview"` on failure).
11. **Signal safety, fd recovery and profile id (P1-S2):** SIGINT/SIGTERM/SIGUSR1 handlers
    set only `sig_atomic_t` flags (exit logged after the loop exits); reserved evdev nodes are
    a path-keyed table (one fd per `/dev/input/eventN`, closed before re-discovery) and
    reopen by stored path on `ENODEV`/`EBADF`/`EIO` at the 2 s cadence; the touch fd reopens
    by path (fallback rediscovery); profile switches use `settings_canonical_profile_id(s, requested)` so
    `s->profile_id` and `PLAYOS_PROFILE_ID` never see an unvalidated id.
12. **Theme accent rule and shader guards (P1-S3):** `theme_accent_effective()` is the single
    accent source (fixed ignores slot; `auto` uses the slot table; high-contrast lifts once).
    For a fixed accent `shell_accent_rgb()`, `XMB_GLOW_CYAN`/`XMB_WAVE`/`XMB_FOCUS` and the
    classic focus share that value (`XMB_PRIMARY` = effective*0.65+0.35); `auto` keeps the
    palette tokens/focus. Gradient span is clamped (`render_gradient_range_span`) and shader
    init validates uniforms via `render_uniforms_valid`, releasing owned shaders on failure
    (never the raylib default).

## Render-thread I/O policy (P1-S1)

Allowed exceptions (bounded, documented) after the P1-S1 sweep:

- startup/enter metadata probes on fixed paths (`screen_developer_available`, boot-slot
  refresh, About build-info);
- lazy first-use texture/SVG decode, cached afterwards (icons, covers, splash logo);
- `screen_library_load()` size walk (`game_dir_size_walk`, ≤64 games, ≤4096 entries each) on
  explicit load/refresh — installer disk predicates were extracted in P3-S1; this walk stays a
  bounded on-refresh exception;
- 1 Hz update-path polling (storage status + `statvfs`, Bluetooth/network status) and the
  60 s clock-approximation check;
- input discovery throttled to 2 s / inotify;
- user-action writes (settings flush, playtime, gallery album operations) and the recovery
  log-list scan on "View Logs".

## Traps and known gaps

- **Localization seam (P3-S5)**: audited modules/screens use `shell_str()`; pending
  files are in `tools/check-strings.allowlist` and guarded by `tools/check-strings.sh`.
  `language` defaults to `en` (fallback only); `PLAYOS_PSEUDO_LOCALE=1|2` expands strings and
  `_clipped` logs `pseudo-locale clip:`. Fonts are 291-codepoint subsets — edit
  `tools/font-codepoints.txt` and run `tools/subset-fonts.sh --update` (regenerates
  `src/shell_font_codepoints.h`); no complex shaping (precomposed locales only).
- **Suspend time policy (P3-S4)**: `elapsed_time`, pacing and UI timers are `CLOCK_MONOTONIC`
  (awake time; they pause in s2idle); `shell_resume_check()` detects resume from the
  BOOTTIME−MONOTONIC delta (`src/time_policy.c`), resets retry/refresh timers and cancels
  holds/confirms. `PLAYOS_DEBUG_RESUME_S` simulates one resume; `PLAYOS_PERF_FORCE=1` is
  session-only. Idle frames are ~1 fps, so soak p95 budget is 1500 ms and idle fps is read
  from the last PERF window.
- **Fonts are 96-codepoint subsets**: `assets/fonts` + root Silkscreen are generated by
  `tools/subset-fonts.sh` from `tools/fonts/full/` using `tools/font-codepoints.txt`; adding a
  glyph/codepoint means updating the list and running `--update`, and IBM Plex/Ubuntu faces
  ship renamed (`PlayOS Sans`/`PlayOS Mono`, `Ubuntu derivative PlayOS`) per licence terms
  while the settings ids stay `"plex"`/`"ubuntu"`.
- **Library covers must be PNG**: target Raylib failed to upload JPEG covers; all 12 covers
  under `assets/xmb/library/` are 384×384 PNG.
- **Shared libraylib symbol drift**: `playos-shell` links `libraylib.so.600`; adding a symbol
  to `rcore_playos.c` requires rebuilding/binding the matching raylib before deploying the
  shell or the loader aborts with `symbol not found` and init's restart cap can trip.
- **Library/Store are real (S119)**: `library_live.c` builds entries from the `/data/games`
  scan; `screen_store*.c` use `playos_store_*` (dev mock gated on `PLAYOS_STORE_MOCK=1` +
  `/etc/playos/devd.enable`). Touch taps use the shared one-frame
  `shell_input_touch_tap()` latch; OSK owns input while open.
- **Frame callback timeout is deliberate**: the backend bounds its `wl_surface_frame` wait by
  the 60 Hz deadline so a hidden/stalled surface cannot deadlock.
- Ally reserved buttons are momentary taps (press+release inside one poll) — tap semantics,
  not hold detection.
- Screenshots of a running game use `zwlr_screencopy_manager_v1`; `LoadImageFromScreen()` only
  sees the shell's own surface (`src/screencopy.c`).
- The ALC294/CS35L41 audio card appears seconds after boot; audio init retries with a 1 s
  cooldown.
- Virtual-pad injection (`playos-dev input`) uses `TR`/`TL` for R1/L1 and `DPAD_*`; the shell
  prefers a pad named `PlayOS Virtual Gamepad` when present. Destroying the virtual pad while
  the shell runs leaves its fd hung-up (poll spinner) — restart the shell after `input destroy`.
- PERF scene records (S73): shell windows are single-scene; a screen change discards partial
  intervals and restarts the ≥5 s window. Devd profile blocks concurrent input, so idle scene
  profiles truthfully measure ~1 fps. `suites/shell-scenes.json` + baseline cover
  users/home/library/settings; QEMU is schema/boot smoke only.
- Archived `issues.md` keeps SHELL-01 (UI/loop test coverage) and SHELL-05 (blocking
  mount/sysfs scan on render thread) open; S74 closed modal typography and shell warning polish.
- Screen transitions (S81 crossfade/push, S82 slide) were **reverted** on 2026-12-23 after UX
  feedback — screens cut instantly; `shell_switch_screen` remains the sole transition point and
  `transition` tests the pure helpers.

## Where to change what

| Want to change | File |
|---|---|
| event loop, pacing hooks, idle/busy policy, PERF scene reset | `src/main.c`, `include/shell.h` |
| Wayland/EGL/presentation pacing, MSAA | `external/raylib/src/platforms/rcore_playos.c` |
| add/change a screen | `src/screen_<name>.c` + decl in `include/shell.h` + one row in `src/shell_screens.def` |
| tokens/palettes/theme descriptors | `src/shell_tokens.h`, `src/shell_theme.c/.h` |
| OpenXMB visual kit / classic chrome | `src/xmb_ui.c/.h`, `ui_chrome.c/.h`, `shell_background.c/.h` |
| login/profile management | `src/screen_users.c` (+ `settings.c` profile store, trusted `set_active_profile`) |
| Home / Game Library | `src/screen_home.c`, `home_model.c`, `screen_library_view.c`, `library_model.c`, `library_live.c` |
| Store / Downloads | `src/screen_store*.c`, `store_model.c`, `store_backend.c`, `store_runtime.c`, `downloads.c`, `downloads_ui.c` |
| Network/System | `src/screen_network.c`, `screen_network_view.c`, `screen_system.c`, `screen_system_view.c` |
| classic screens | `src/screen_{settings,gallery,game_detail,about,time,recovery,installer}.c` |
| PERF record format/scene | `src/perf_stats.c/.h`, `src/main.c`, `playos-spec/src/performance-metrics.md` |
| memory map | this page + [`architecture.md`](architecture.md), [`devquality.md`](devquality.md), [`issues.md`](issues.md), [`restructure.md`](restructure.md), [`maturity.md`](maturity.md) |
