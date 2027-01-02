# playos-shell — dev quality

> **scope** quality assessment of the shell module: grades, strengths, weaknesses, patterns ·
> **last-verified** 2027-01-02 · **source of truth** [`../../CODE-REVIEW.md`](../../CODE-REVIEW.md) +
> `playos-shell/src/` (read) · **cost** ~1.5k tokens

Grades mirror the shell row of `CODE-REVIEW.md` (§Scorecard). They are judgement; the evidence
is what matters. The 2026-12-19 close-out re-read the tree after Sprints 68–73 (OpenXMB kit and
screens, token convergence, PERF scene attribution, scoped busy hooks, Settings tab nav).

## Grades

| Dim | Grade | Justification |
|---|---|---|
| A Structure/layering | **B** | Clear screen split: OpenXMB kit/screens + classic chrome/background over shared `shell_tokens.h`; owned state structs in `shell_screen_state`; Gallery GPU handles remain module-local resources by design. |
| B Readability | **B** | Hardware/design quirks documented at the line they bite (Ally taps, audio card, EDID refresh, pacing fallback, virtual-pad fd spin); stale comment and System modal typography closed in Sprint 74. |
| C Errors/robustness | **B** | Shared tolerant `json_util` replaces six readers, bounded screencopy, hold-to-confirm, timeout-bounded frame callback, fallback fonts; SHELL-05 blocking mount/sysfs scan on screen enter remains open. |
| D Resource mgmt | **B−** | Bounded buffers and explicit texture/font fallbacks; startup fallback fd leak fixed (S70), Gallery GPU handles unloaded/reset; cover/icon caches are process-lifetime by design. |
| E Consistency | **B** | One token header, one theme descriptor registry, shared `ui_chrome` helpers, explicit `shell_switch_screen`; legacy Media Bar removed; System modal uses UI roles/theme and the shell build is warning-free (S74). |
| F Testability | **B−** | 42 host suites cover pure models/helpers (`store_model`, `downloads` incl. QUEUED/fields, `library_model`, `shell_state`, `update_flow`, `transition`, `hud_model`, `hold_confirm`, `motion`, `time_policy`, `strings`, `screen_registry`, `installer_model`, `user_name`, `system_model`, `home_model`, `perf_stats`, `layout_math`, `json_util`, `gallery`, `settings`, `theme`, `timezone`, `icons`, `shader_compat`, `sdf_math`, `svg`, `screen_wiring`, `library_view`, dev/bt/settings/cloud models); screen drawing/evdev/loop still mostly device-verified. |
| G Docs | **B+** | `AGENTS.md` and memory-map refreshed for OpenXMB, token kit, state ownership, scene PERF and the 40 suites; `Sprint-74.md` closed residual polish (modal roles, stale comment, 23 warnings). |

Overall **B−** (up from C+): structure/consistency/testability improved through S68–S73;
remaining debt is UI/loop test coverage (SHELL-01) and blocking scans on enter (SHELL-05).

## Strengths

- **Shared OpenXMB/classic seams that earn their tests**: `update_flow` reducer, `hud_model`
  perf-profile names, `library_model`/`home_model`, `perf_stats` golden vectors + scene reset,
  `layout_math` pure geometry, `json_util`, `shell_screen_state` resets,
  `icon_registry`, `gallery_scan`, `settings`, `timezone`, `theme`, `transition`, `downloads`,
  `shader_compat`, `sdf_math`, `svg` — 40 suites, 100% host pass.
- **Hardware quirks documented at the line they bite**: Ally momentary reserved-key taps,
  late ALC294/CS35L41 card with retry, EDID preferred timing for 120 Hz, `/EFI` not the boot
  disk, one-byte-too-many `boot.json` fix, virtual-pad `TR`/`TL` mapping.
- **Bounded screencopy**: frame guard cap and every Wayland listener slot filled.
- **Defensive UX**: destructive actions use hold-to-confirm; installer input-gated during
  transitions; frame pacing cannot deadlock on a hidden surface because callback wait is
  bounded by the deadline.
- **Performance policy is measured**: event-driven `poll()` idle/suspended loop and opt-in
  frame-callback pacing; Ally 1920×1080 idle 1.0 fps / 0% shell CPU, active 60.0 fps
  (16.67 ms avg, p95 ~20 ms), suspended 0% CPU. Busy hooks are scoped to the active screen
  so a stale Home animation cannot pin Library/Settings at 60 fps.
- **Dev Companion hooks**: dev-gated `PERF` records now carry single-scene `scene` tags
  (S73) with `summary.scenes` in devd profile reports, `playos-dev monitor` scene display,
  and `suites/shell-scenes.json` + Ally baseline evidence.

## Weaknesses (ranked)

1. **Test coverage of screens/loop (SHELL-01)** — pure helpers are well covered; drawing,
   evdev input, carousel math and the event loop still need device runs for regression
   coverage.
2. **Blocking syscalls on screen open/action (SHELL-05)** — `settings_install_payload_present`
   (`screen_settings.c`) mounts candidate partitions from `/sys/class/block`;
   `screen_installer.c` scans disks in enter; both run on the render thread.
3. **Remaining placeholder surfaces** — Game Library/Store are real as of S119 (real
   `/data/games` provider + `playos_store_*` screens); remaining placeholders are the Cloud &
   Remote tab and minor quick-card/Media/profile actions.
4. **Manual verification gaps** — Network secure-connect OSK/disconnect/forget not exercised
   on-device because SSH runs over device Wi-Fi; update Check/Apply present/wired but real
   apply/reboot is manual; QEMU validates PERF schema/build only, not live profile output.

## Patterns

- **Screen triad** `screen_NAME_enter/update/draw` everywhere, plus `hud_owns()` for OpenXMB
  screens that draw their own top chrome.
- **Explicit routes** via `shell_switch_screen()`; Home/Library/Network/System/Settings are
  separate screens rather than hidden composite modes.
- **Owned controller state** in `shell_screen_state` with reset hooks; module-local GPU
  resource caches with unload/reset.
- **Pure-model extraction**: `update_flow`, `hud_model`, `hold_confirm`, `layout_math`,
  `gallery_scan`, `library_view`, `library_model`, `home_model`, `perf_stats`, `json_util`
  follow the same no-Raylib/IPC + host-test shape.
- **Two geometry idioms, one token header**: OpenXMB design units (`u = H/720`) for XMB
  screens; classic fractional roles (`UI_*`, `ui_font_scale`) for classic panels.
- **Direct evdev trusted input** with remap DB, calibration and virtual-pad preference; no
  Raylib gamepad lag for shell navigation.
- **Analytic SDF primitives (S75)** — `sdf_math.c` mirrors the GLES3 SDF shader in
  `render_util.c`; rounded rects/capsules, circles, rings/sectors and arcs use per-quad
  uniform updates with explicit rlgl flush, and Raylib default-shader-ID detection keeps a
  runtime fallback.
- **SVG asset rasterization (S76)** — `shell_svg.c` wraps vendored PlutoVG/PlutoSVG to
  rasterize shipped SVG sources to cached straight-alpha RGBA textures on first icon load;
  PNG and procedural glyphs remain fallbacks, and third-party licenses ship in assets.
- **Vector renderer decision (S77/ADR-0022)** — isolated NanoVG/nanovgXC spike measured
  classic NanoVG fastest and cleanest (1.04 ms avg 1080p), XC slower with a small-icon GL
  artifact; naive RLGL interop corrupted the next raylib frame, so adoption is **NO-GO now**
  (S75 SDF + S76 SVG remain production) with a documented runtime-vector trigger.
- **Stitch consistency (S78)** — contract/recipe map Stitch labels/tokens to shell; `screen_wiring`
  guards 23 enum screens; Settings uses the OpenXMB Kit; Store family is wired from Home;
  Stitch-only gaps (Cloud & Remote, full Media, Login variants) are recorded in the
  contract gap register.

## Honest note

Device verification for S68–S73 was done via hot-swapped Buildroot shell/devd binaries and
bind-mounted raylib where the shell ABI changed; full replacement images are not built for
these hot-swap sessions. QEMU boot/recovery/install checks cover boot and no-GL paths;
softpipe QEMU numbers are never baselines. Sprints 68–74 are closed; the shell build has
zero warnings from its own sources (only vendored raylib `jar_mod.h` remains).
