# STATUS

> **scope** the only current-state document in this map ·
> **last-verified** 2026-12-19 · **source of truth** `playos-spec/src/sprints/roadmap.md`, `playos-refdistro/versions.lock`, repo HEADs ·
> **cost** ~5.5k tokens
>
> States: `done` · `progress` · `spec` (specified, no code) · `parked` (code done, verification open).
> Evidence: `device` (ROG Ally) · `qemu` · `zenbook` · `host` (ctest) · `none`.

## Sprints

| Sprint | State | Evidence | Note |
|---|---|---|---|
| 0–12 | done | device (2: host/nested) | boot, init, compositor, shell, storage, launch, audio, power, installer, A/B, sandbox |
| 9.5 / 13 / 13.6 / 13.7 / 14.5 | parked | device | implemented; only device-verification closes remain (see §Parked) |
| 14 | done | device | production readiness, signed preview release |
| 15 | parked | host + emulator | SDK done; one check open — desktop windowed run |
| 16 | done | device | `playos-net` Wi-Fi, verified on the Ally 2026-09-24 |
| 17 | done | device | touch + OSK (input transport corrected by ADR-0013) |
| 18 | superseded | — | LVGL shell port T1–T10 retired by S28; T11/T12 cancelled (ADR-0014) |
| 19 | done | none | marketplace assessment only, by design |
| 20 | spec | — | media/browser strategy; not started |
| 21 | done | device + QEMU | local user profiles complete 2026-12-15: default `default` = **Player 1** (blue), boot picker, unlimited Add User (OSK+colour), Guest wipe, Manage/Switch User, per-user saves/cache/screenshots/settings split, profile-scoped env/Landlock, `.migrated-v1`; host ctest 10/10+6/6+2/2+6/6, devd-util 1/1; QEMU 38/38 (migration/settings/picker/IPC/guest/game env+paths; QEMU kernel lacks Landlock); Ally 49/49 (migration, Landlock EACCES denied other profile/config, unmodified sample game under two users, reboot persistence, UI screenshots); devd profile-aware shot/config/status/doctor. Image `dev-s21-20261215c` (slot B, `/init`+shell hashes match) |
| 22 | parked | device | LVGL spike, go/no-go confirmed 2026-09-26; partial-upload rendering unexercised |
| **28** | **parked** | device screenshots | Media Bar core + Games — delivered; S29 completed the surface; controller routing/frame/touch parked |
| **29** | **parked** | device screenshots | Media Bar completion — four columns, five-tab Settings, theme, rail-less recovery/installer; input matrix/frame timings parked |
| 30 | done | device + qemu | Dev companion — protocol, CLI/MCP, init auto-spawn and production exclusion verified; Ally auto-spawn path parked |
| 31 | done | device | network A/B update via devd/CLI: slot flip/health, /data intact, tamper/oversize/name/game-running rejected; devd hot-swapped, image rebuild needed for persistence |
| 32 | parked | device screenshots | interaction & feedback: toast/thumbnail, focus helpers, reduce motion, UI sounds; tone feel/smoothness pending a human check |
| 33 | parked | device screenshots | information surfaces: status modes (1/0 migrated), About, playtime/last-played/size; a real playtime session parked |
| 34 | parked | device screenshots | robust flows: empty states, network line, live update reason, installer summary, recovery hold/log metadata; no-radio + destructive hold parked |
| 35 | parked | device screenshots | library groups, favorites, recent, filter/no-match, view tests; OSK typing/Y toggle/touch parked |
| 36 | parked | device screenshots | five palettes, accents, clean gradient background (waves/sparkles removed), rail 0.34, crisp typography, license, tests; perceptual checks parked |
| 37 | parked | host tests | versioned settings store, migration, backup; on-device migration parked (Ally offline) |
| 38 | parked | host tests | screenshot gallery: scan tests pass; device grid/viewer/delete/memory parked |
| 23 | done | device + QEMU + CI | internet updates: 23.1–23.4 complete; **`dev-v0.3.4` on the Ally** (both slots 0.3.4 good, active A, `/EFI` mounted). Device verified: 0.3.2→0.3.4 apply; tampered manifest → `checksum_mismatch`, nothing staged; broken-rootfs bundle → 3-strike rollback (`slot_a boot_count 3 / bad`, active B) without USB, then slot A repaired. QEMU shell-driven E2E 26/26. Fixed on the way: clean-install `boot.json` version (init `30e5b68`), missing `/EFI` rootfs + uninitialized apply state (init `91e9752`, post-build `/EFI`) |
| 24–27 | spec | — | marketplace v1; S25 gated; website; S27 identity backbone reviewed ready |
| 39 | parked | device | local-only Galaga PSP port: musl+glibc builds, install, launch, 4× fill with a widened 480 px field and 20-column/80-enemy formation, uncapped per-press fire, smooth ship movement, bullet shimmer + exhaust trails + acceleration, 99 lives + dual start (1920×1088, 8 px overscan), 120 Hz render/60 Hz logic; controller/audio human check parked |
| 40 | done | device (user) | HDMI hotplug fix (per-output listeners/addons) + Mirror / Only External policy + Display row; runtime bind-mount/devd deploy, user-confirmed with 4K monitor |
| 41 | done | device | devd display/config/games/slots/log filters; rollback parked (destructive); devd hot-swapped, image rebuild for persistence |
| 42 | done | device | service hotswap/deploy --all, UDP discovery + cache, screenshot burst/region/baseline/diff; devd hot-swapped, image rebuild for persistence |
| 43 | done | device | virtual gamepad/keyboard + suite runner; display/game suites pass; one-time USB image for UINPUT |
| 44 | done | device | observability/transport: crash triage, perf percentiles, raw/resumable push, screen stream; shell+devd hot-swapped, image rebuild for persistence |
| 45 | done | device + CI | device farm: stable ids/caps, registry, flock (`device_busy`), `test --all`, aggregate report, scanner + self-hosted workflow; runner green, image rebuilt |
| 46 | done | device + qemu | boot-chain A/B: manager, installer layout, bundle v2, init selector/attempts, CLI `update --boot`; Ally verified update, tamper rejection, rollback and v1 rejection |
| 47 | done | host + live NTP + device | system time: SNTP in init, floor beats a wrong firmware clock, `/run/playos/time/status`; clean reboot proved `using floor … over firmware …` at 2.9 s; System/Power split verified. Parked: suspend wake test, Wi-Fi profile persistence (S16 defect) |
| 48 | done | host tests + device | Wi-Fi profiles: boot rejoin, silent reconnect, wrong key leaving the profile intact, and Forget→prompt all verified on the Ally; retry/re-arm, `saved` flag, `wifi` verbs. A network never joined is inherited, not separately tested |
| 49 | done | host tests + device | time zone selection: IANA zones + tzdata (+295 KB), zone list in Date & Time, local-time manual entry; Athens selected, correct on screen, survives reboot (owner-confirmed) |
| 50–52 | done | local-only | Galaga arcade polish, cabinet pass and Endless Assault; implemented/owner-observed 2026-12-08; not a release artifact |
| 53 | parked | device + host | METracker sample port complete 2026-12-16: shipped sample `com.playos.sample-metracker` (samples `57353a7`), SDK device+desktop builds, PSP grep gate 0, package installs bin/manifest/icon/3 mods; Ally launch/audio/1080p/119–120 fps/clean TERMINATE (code 0) verified; human controller feel, audible audio and background/resume checks parked |
| 54 | done | device + emulator + host | Raylib GLSL 330→ES3 translation complete 2026-12-17: `playos_shader_compat.h` hooked in `rlLoadShader()` behind `PLATFORM_PLAYOS && GRAPHICS_API_OPENGL_ES3`; shell ctest 7/7 + ASan; SDK docs; rebuilt ally/emulator `libraylib.so.600` verified in squashfs; emulator musl test rendered; Ally (rebuilt lib bind-mounted, restored) translated upstream GLSL 330 pair (`id=6` vs default `3`, 721 frames) and `cel-shading` ES3 rendered; Ally rootfs rebuilt, device 0.3.5 until next update; shell pin `ca3a8fb`, spec `09d62fd` |
| 55 | done | device + QEMU + host | Graphics stack enablement complete 2026-12-17: Ally dev+prod now ship GLVND (`libEGL.so.1`/`libGLESv2.so.2`/`libGL.so.1`, Mesa `libEGL_mesa`/`libGLX_mesa`, `/usr/share/glvnd/egl_vendor.d/50_mesa.json`) and Vulkan loader 1.4.317 + RADV (`libvulkan.so.1`, `/usr/share/vulkan/icd.d/radeon_icd..json`), Xorg/Xwayland unset; Landlock RO paths `/usr/share/vulkan/icd.d` + `/usr/share/glvnd` (init ctest 10/10); `gfx_probe` PASS root + sandboxed on Ally (GLES 3.2, GL 4.6 Core radeonsi, Vulkan 1.4.354 RADV); cel-shading rendered on GLVND image (EGL 1.5); dev rootfs +3.2 MiB (65.34 MB), prod 60.48 MB; prod QEMU boot check OK; init `f7126c7`, spec `8caab98` |
| 56 | done | device + host build | Game window/Wayland contract + raw WSI clients complete 2026-12-17: `game-window-contract.md` published/linked (launch env, globals, configure/first-frame, launch-state role classification, SIGSTOP/duplicate FOREGROUND, SIGTERM clean exit, input/audio/storage/exit); `gl-wsi-demo` (GLES3 + GL46 option) and `vulkan-wsi-demo` (Vulkan 1.3 + committed SPIR-V) no raylib, conditional packaging guarded by LIBGLVND/VULKAN_LOADER (QEMU sample build clean), Ally dev/prod rootfs seed both; Ally sandbox tests: GLES3/GL46/Vulkan WINDOW lines (ES 3.2, GL 4.6 Core, Vulkan 1.4.354 RADV), 1920x1080 screenshots, SYSTEM background/SIGSTOP/resume, libplayos A/B input, TERMINATE code 0; cel-shading regression OK; QEMU dev rootfs rebuilt/booted with overlay + fresh data disk (19 games seeded incl. both WSI samples); samples `68c4998`, spec `c81e513` |
| 57 | done | host + emulator + device | Renderer-agnostic SDK core complete 2026-12-17: layered export (core toolchain/libplayos/Wayland-EGL-GLES-GL-Vulkan-ALSA headers+link closure+normalized pkg-config + wayland-protocols XML; raylib under `sdk/frameworks/raylib`, host raylib under `.../desktop`; desktop shim only under `sdk/desktop/install`), fixed `playos.pc` prefix/raylib coupling, isolated build-script pkg-config, `build-device`/`build-desktop` extra CMake args, smoke checks; export idempotent; all 17 raylib samples device+desktop; raw GLES3/GL46/Vulkan device builds musl + no libraylib; emulator `build-emulator.sh gl-wsi-demo` PASSED; Ally SDK-built GLES3 sample launched 1920x1080 EGL 1.5/GLES 3.2 Radeon clean exit; docs/`setup-ubuntu.sh`/memory-map recipe 17; tools `c30d757`, refdistro `5f95d2d`/`5bf43a9`, spec `ca1e990` |
| 58 | done | host + images + device | Raylib ES3 + desktop GL 4.3 framework variants complete 2026-12-18: `libraylib-gl43.so.600` built from the same vendored source (EGL_OPENGL_API + 4.3 core + GLAD via eglGetProcAddress; no libGL/GLESv2 NEEDED), ES3 `libraylib.so.600` ABI identical (933 symbols); `playos-raylib-gl43` hidden package + wrapper option + SDK export `raylib-playos-gl43.pc`; both libs in dev+prod rootfs squashfs; smoke green, all 17 raylib samples device+desktop; Ally SDK-built probe: OpenGL 4.6 (Core Profile) Mesa 26.1.6, RL_OPENGL_43, native #version 330 shader id 6, no S54 translation log, 1920x1080 screenshot, 55.79 fps, clean terminate exit 0; ES3 final-lib regression translates 330 + PASS; shell `23cbe82`, spec `1e7d129` |
| 59 | done | host + qemu + emulator + device | Graphics SDK tooling/templates implemented 2026-12-18: `PlayOSShaders.cmake` host GLSL→SPIR-V (glslangValidator 15.1.0; clear missing-tool error), templates `gl-wsi` (GLES3/GL46/desktop), `vulkan-wsi` (generated SPIR-V), `raylib-game` (ES3/GL43 device pkg-config + desktop `RAYLIB_DIR`), `validate-templates.sh` 7 checks wired into `smoke.sh`; `docs/graphics.md` capability matrix/limits/porting guide + `docs/sdk.md` updated; host ctests 10/10,2/2,6/6,7/7,1/1; all 17 raylib samples device+desktop 0 fail; smoke + templates ok; emulator `gl-wsi-demo` PASSED; QEMU boot check OK; dev/prod squashfs contain both raylib libs + raw samples; Ally checks 2026-12-18 (image 0.3.7, pre-S58): gfx_probe root+sandbox PASS (GLES 3.2, GL 4.6 Core, Vulkan 1.4.354 RADV/loader 1.4.317), SDK raw gl-wsi GLES3/GL46 + vulkan-wsi WINDOW lines + clean TERMINATE code 0, cel-shading ES3.2, raylib GL43 probe PASS 55.84 fps (game-local lib), shell screenshot/bench 8.2 fps idle, mvp-smoke/perf-baseline/boot-timeline collected (boot ready 3.104 s); QEMU shell update E2E **26/26 PASSED** under TCG after shell debug-screen fix (`ad8b3b0`) + test screenshot-path fix; Ally updated to rebuilt dev image (`dev-s59-20261218` bundle, slot a) with system ES3/GL43 libs + raw WSI samples (system-lib GL43 probe PASS 55.95 fps); docs/graphics.md + memory-map updates; tools `c519b5e`, spec `f2b4806`/`782aeb0` |
| 60 | implemented (core) | device + host | XMB-inspired shell/login visual polish implemented 2026-12-18: Inter OFL font + updated typography/metrics (`ui_metrics` quantizer), `ui_tokens`/`layout_math`/`ui_chrome`/`hud_model`/`shell_hud`/`background` ribbons/glows, vertical-rail Home + horizontal cards/Games shelves, hero Game Detail, profile-card picker (Create New User → users → Guest) + glass modals, Settings/About/Time/Gallery/Recovery/Installer restyle (Recovery/Installer static no-wave path), 16 original SVG/PNG icons + registry/procedural fallback; host ctest 10/10 (new layout_math/hud_model/icons); package rebuilt + deployed to Ally (`7d68a5e…`), screenshots/OCR verified login/manage/Home/detail/Settings/About/Gallery/Recovery/Installer/Network/System, HUD full+off, idle 8.2–8.4 fps; shell `0e4834f`/`06040ff`, spec `4db7b81`/`d99a0ac`. Second pass: 5-theme + 4-accent matrix, reduce_motion, device procedural fallback (assets hidden), 720p host pass, Game Detail launch/terminate + Settings/Network/System→About/Power flows, interaction 51.3–55.5 fps p50 16.7ms p95 19.4ms; fixes `4020cb3` (Games lands on first game row) + `36201dc` (background overdraw trim); `make ally-build` + `make ally-production-build` both green (64M/59M squashfs contain S60 shell/Inter/16 icons). Parked: physical/touch + human aesthetic, Recovery/Installer no-GL hardware, QEMU boot smoke, strict p95 <16.7ms |
| 61 | implemented | host + device (partial drive) | Screenshot Albums implemented 2026-12-18: per-profile album directories under `screenshots/`; `gallery_scan` album field + validation + recursive All / single-album scan + sorted album list + hidden/symlink ignore; gallery X Albums menu (All/albums/Create + Rename/Delete hints), START Move (remove/albums/New Album), OSK create/rename, delete album returns screenshots to root, album badges, scoped empty states, S60 glass modals/hints; host ctest 10/10 (extended `test_gallery`); target shell `0a9d15ee…` deployed; Ally verified Albums modal, TestAlbum scope + empty state, Create OSK prompt; parked: full on-device move/rename/delete drive (devd virtual pad START maps to DPAD_UP) + physical-controller walkthrough; shell `a4c05b2`, spec `0c6a0bb` |
| 67 | implemented | host + CI | Faster CI image builds implemented 2026-12-18: Buildroot ccache (`BR2_CCACHE=y`, basedir, 1 GiB cap) in all 5 defconfigs; ccache + paired host/stamp caches (`cache/host-stamps.tar`) across dev-release/release/production-build/intel-build/qemu-build; `host-efivar` excluded/rebuilt (its `makeguids` uses `-march=native`); optional `PLAYOS_CACHE_TARGET=1` target pilot (gated off), `PLAYOS_RUNNER` self-hosted routing + preflight/concurrency, dev-v* tags publish dev-latest via ally-dev+dev-channel only (Intel/prod/aggregate dispatch dry-run; fixed missing dry-run guard); docs `docs/ci-build-cache.md` + recipe 12. Dry-run evidence: cold 50321577578 (Ally dev 1h16m/prod 1h04m/Intel 3h33m), warm 50401190479 (**Ally dev 15m05s/prod 13m36s/Intel 18m27s**, ccache hits 57–61%/37% Intel; no host-gcc rebuild; dev-latest unchanged; cache 6.42 GB after pruning 9.82 GB legacy entries). Tag validation: `dev-v0.3.10` (`50471898125`) ran only Ally dev + dev-channel — Ally dev 15m40s, dev-latest published 0.3.10 at 09:56 UTC, Intel/prod skipped; cache usage 6.98 GB. Target-cache pilot was validated and rejected (restore failed at BusyBox without build dirs; `PLAYOS_CACHE_TARGET` unset, `target-v1-*` deleted; host+ccache kept); optional self-hosted runner not provisioned; refdistro `46d1370`/`3db638c` |

| **62** | **done** | host + QEMU + device | Performance metrics contract implemented 2026-12-18: `performance-metrics.md` (schema, origin/role, V1–V3 golden vectors, methodology), header-only SDK `playos_perf.h` exported to `$SDK/include/playos_perf.h`, init dev-gated `PLAYOS_METRICS=1` for games, shell rendered-frame `PERF` records, compositor per-role `PERF` (new overlay counter), `sdk-reference` helper integration; no ABI/library change. Evidence: host ctests 11/11 init, 11/11 shell, 2/2 compositor + helper/tools tests; QEMU boot + game PERF; Ally `dev-s63-20261218b` shell/compositor PERF + sdk-reference game 55.67 fps with `PLAYOS_METRICS=1`. Parked: production image rebuild/lint (marker-gated path inactive without devd.enable); QEMU TCG schema only. Pins: init `f9c8f85`, shell `acb1a19`, compositor `c1c6430`, samples `a0956d2`, spec `24a2532` |
| **68** | **done** | host + device | OpenXMB UI kit/tokens implemented 2026-12-19: shared `xmb_ui`/`xmb_layout` kit replaces duplicated Home/Users chrome; home/library flows preserved; host suites extended |
| **69** | **done** | host + device | Home/Game Library split implemented 2026-12-19: explicit `SCREEN_LIBRARY`, `home_model`/`library_model`, placeholder provider + cover registry; Home carousel/quick cards updated |
| **70** | **done** | host + device | Navigation/state/JSON hygiene 2026-12-19: `shell_switch_screen` sole transition, owned `shell_screen_state`, shared `json_util`, fallback fd closed; 16 host suites |
| **71** | **done** | host + device | OpenXMB Network/System/Power screens and Media Bar retirement 2026-12-19: `SCREEN_NETWORK`/`SCREEN_SYSTEM`, `shell_theme` descriptors, `shell_background`, `screen_network` model state in `s->network`, legacy `media_bar*` deleted; Ally flows verified |
| **72** | **done** | host + QEMU + device | Classic token/chrome convergence 2026-12-19: single `shell_tokens.h`, theme palette/accent descriptors, primitive outline hint renderer, seven classic screens migrated to UI font roles/theme/semantic colours; Recovery/Installer static/no-GL; 16 host suites |
| **73** | **done** | host + QEMU + Ally | Per-scene shell PERF attribution 2026-12-19: optional `scene` + single-scene window reset (`perf_window_reset`/`perf_format_record_scene`), devd parser/summary.scenes/bench/perf scene, playos-dev monitor `scene=`/suite `expect_scene`/baseline scenes, `shell-scenes` suite + Ally baseline; shell `e5e8876`, tools `f185847`, refdistro `e4aefbe`; host 16/16 + devd 1/1 + Python 36/36; QEMU rootfs boot check; Ally scene profiles all 1 fps idle after busy-hook fix |
| **74** | **done** | host + Ally | Shell residual polish/warning cleanup 2026-12-19: System/update/power modal on `ui_font_scale` roles + theme colours (track `t->text_*` 0.10, accent fill), stale installer comment fixed, all 23 shell-source warnings cleared (raylib `jar_mod.h` out of scope); shell `ba2e061`, spec `f8db318`, refdistro `13c7f29`; clean host build zero shell warnings + ctest 16/16, Buildroot shell rebuild, Ally power-confirm/update-available modal screenshots/OCR at 1920×1080 |
| **75** | **spec** | — | SDF vector primitives for shell UI (rounded rects/capsules, circles/rings/arcs; analytic AA shader + Raylib fallback; `sdf_math` host tests) — see `playos-spec/src/sprints/Sprint-75.md` |
| **76** | **spec** | — | SVG asset rasterization and texture cache (vendored PlutoVG/PlutoSVG, cached straight-alpha SVG icon textures, PNG/procedural fallback) — see `playos-spec/src/sprints/Sprint-76.md` |
| **77** | **spec** | — | Vector renderer evaluation spike: NanoVG vs nanovgXC, measurements, ADR-0022 GO/NO-GO and adoption trigger — see `playos-spec/src/sprints/Sprint-77.md` |
| **63** | **done** | host + QEMU + device | Dev companion profiling/tune/monitor/baseline complete 2026-12-18: devd `metrics.c` parser + truthful `bench` targets, richer `perf` (games/GPU/thermal/power/audio), `logs game:<id>`, `profile` JSON+CSV reports (20 retained, `reports/…` download), capability; CLI/MCP `bench --target`/`logs game:`/`profile`/`tune`/`monitor`/`compare`, suite thresholds + `profile` step, baseline compare/update + `suites/bench-smoke.json` + populated `baselines/ally-1080p.json`; fixed log-tail ring buffer and empty-window timestamp reset. Evidence: devd-util 1/1, Python 33/33, check-sprints/mdbook/check-map clean; QEMU schema/profile/tune/game helper; Ally `dev-s63-20261218b` (slot A good) real bench 8.09 fps/119.78 fps game, profile/tune/power/GPU/audio, `bench-smoke` baseline update + two passes. Parked: production image rebuild/lint; QEMU TCG FPS thresholds |

Execution order is **not** numeric: the roadmap's "Implementation Order" lanes win
(A = shell modernization, complete through S40; B = identity S27→S25/S26; C = profiles/updates/store).

## Pins vs HEAD (drift = image does not contain local work)

| Component | Pin | HEAD | Drift |
|---|---|---|---|
| spec | `f8db318` | `10baae8` | docs only: Lane H S75–S77 + ADR-0021/S75-S77 reviews not in pinned image |
| init | `f9c8f85` | `f9c8f85` | — (S62 dev-gated PLAYOS_METRICS) |
| compositor | `c1c6430` | `c1c6430` | — (S62 PERF records) |
| runtime | `e680f2f` | `e680f2f` | — (S21 profile wrappers) |
| platform-api | `e9acf0b` | `e9acf0b` | — (S21 storage helpers) |
| shell | `ba2e061` | `ba2e061` | — (S68–S74 OpenXMB/token/scene PERF + modal/warnings) |
| samples | `a0956d2` | `a0956d2` | — (S62 optional PERF helper in sdk-reference) |
| raylib / buildroot | `dbc56a8` (6.0) / `d38b4915` | — | — |

Kernel `6.12.103`. `versions.lock` is the contract for fresh clones and CI; the workspace
builds the working tree because `src/playos-*` are symlinks to the sibling repos.
The Ally currently has the S74 shell hot-swapped (plus bind-mounted `libraylib.so.6.0.0`; binds last until reboot) on top of the `dev-v0.3.10` image; `/etc/playos/build-info` remains `dev`/`0.3.10`. Baseline `baselines/ally-1080p.json` (S63) and `baselines/ally-1080p-shell-scenes.json` (S73: users/home/library/settings each ~1 fps idle) were recorded from this device. `dev-v0.3.10` is the latest published dev tag; `dev-v0.3.3` is broken (no `/EFI`).

## Parked checks (code done, proof missing)

1. **S32 tone feel and motion** — tone levels/click-free envelope, focus glow aesthetics, reduce-motion smoothness; needs a human ear/eye.
2. **S28/S29 input matrix on the Ally** — controller routing across four columns, Settings panels, theme switch, OSK connect, launch/return, touch, per-screen frame times and the 12 ms budget. Every panel was captured via the dev debug selector; input could not be injected (no `/dev/uinput`).
3. **S22 partial-upload rendering** — `LV_DISPLAY_RENDER_MODE_PARTIAL` + `glTexSubImage2D`; the spike's static screen flushed once.
4. **S15 desktop windowed run** — `sdk/scripts/build-desktop.sh playos-samples/sdk-reference`, run `build-desktop/bin/game`; repro in `Sprint-15.md`.
5. **S14.5 forced failure** — kill `playos-install-worker` mid-install; expect the error card, not a stalled bar.
6. **S14.5 standalone installer rerun** — `PLAYOS_INSTALL_TARGET=… playos-installer`.
7. **Live-path boot 5.63 s** vs the <5 s target — device-bound (dock USB hub); installed path is 3.28 s and meets it.
8. **F3 no-DRM case** — recovery needs no GL, but a machine with no DRM device still needs a console text UI.
9. **S39 controller/audio/suspend** — the local Galaga port renders at 4× fill, runs ≥60 fps and exits cleanly under scripted play; physical D-pad/stick/A/B feel, audio output and the real overlay suspend/resume path need a human.
10. **S60 human/perf checks** — physical controller/touch walkthrough, human aesthetic/contrast sign-off for high-contrast/OLED, Recovery/Installer no-GL hardware case (F3 no-DRM), QEMU boot smoke after image rebuild, strict interaction p95 <16.7 ms (measured 19.4 ms).
11. **S53 METracker human checks** — physical controller walk-through/feel, audible audio quality and the real overlay background/suspend/resume path (automated launch/audio/1080p/119–120 fps/TERMINATE already verified).
12. **S62/S63 production-image gating and QEMU FPS thresholds** — dev images verified on QEMU/ROG Ally; production images were not rebuilt/linted (dev-marker-gated paths), and QEMU TCG/softpipe is too slow for FPS thresholds (schema/tooling only).

## Next up

1. **Lane H — S75 → S76 → S77** (ADR-0021): SDF vector primitives, SVG asset rasterization/cache, then the timeboxed NanoVG/nanovgXC evaluation spike and ADR-0022.
2. **S27 → S25 → S26** (identity backbone → PlayOSUniverse linking → website backend).
3. **S24 marketplace v1** (S23 + the Store screen are ready).
4. **S64** — Benchmark workloads and regression CI (next in the profiling lane; then optional S65 profiling image and S66 HUD) — see roadmap lane D.

## Settled — do not re-investigate

- Shell's ~8 fps idle rate is the **idle policy**, not a defect; animated UI must mark itself busy.
- Samples do not ack `BACKGROUND`; init `SIGSTOP`s them. Known, cosmetic.
- The LVGL shell is retired (ADR-0014); `playos-lvgl` remains only for the overlay OSK.
- Image CI is manual-only (`qemu-build`, `intel-build`, `production-build`); releases are tag-driven (`v*`, `dev-v*`) — see `RECIPES/12`.
- `03-repositories.md`-era claims that Wi-Fi/installer/recovery are unbuilt are obsolete.
- 2026-09-12 / 09-13 fixes (RollbackSlot `boot.json`, 4 s recovery watch, hidden-overlay input,
  Ally d-pad, screencopy SIGABRT, overlay first-show dismiss, F3) are closed — details in `09-next-steps.md`.
- **T9 CI release run:** `release.yml` dry-run run `49654764851` completed green (2026-12-15; no GitHub release created).

## Open follow-ups (not sprint work)

- Installer `wipefs`-on-reinstall symptom never re-tested since the mount-release change.
- Internal install runs the **old** kernel: the A/B payload is rootfs only.
- QEMU guest `compositor-stderr.log` showed stale lines once; dev tooling only.
- Spec `testing.md` gaps: P5 hostname identity, P6 missing dev tools, P7 `playos-ctl` unimplemented.
- `PlayOS Device Test` workflow failures `49671648706` and `49819885235` were preflight `doctor` failures with the Ally offline; rerun when the device is online (no code fault found).
