# SDL3 porting — SDK framework, playos_sdl bridge and Taisei

> **module** cross-cutting: `playos-tools/ports` + `playos-tools/sdk/frameworks-src/playos-sdl` +
> `playos-tools/docs/sdl3-porting.md` · **last-verified** 2027-01-02 · **source of truth**
> `playos-spec/src/sprints/Sprint-104.md`–`Sprint-108.md`, `playos-tools/docs/sdl3-porting.md`, `MATURITY/sdl3-porting.md` ·
> **cost** ~1.8k tokens

## What it is

The SDK-only path for porting an upstream SDL3 game to PlayOS: the S104 image runtime carries SDL3
3.4.20 + closure, S105 exports `sdk/frameworks/sdl3` + Meson cross build, S106 adds the static
`playos_sdl` bridge (libplayos input -> SDL virtual gamepad, lifecycle/SIGTERM, hints/XDG storage),
S107 builds Taisei v1.4.6 as an `org.taisei-project.taisei` bundle, and S108 integrates/verifies it
and documents the generic porting procedure. No Buildroot/defconfig/`versions.lock`/allowlist change
is needed.

## Current state (2026-12-25)

- **S104 done:** all five images carry shared `libSDL3.so.0` + FreeType/libpng/libwebp/zstd/opus/
  opusfile/libunibreak/zlib (plus desktop-GL parity), SDL virtual joystick enabled, HIDAPI/udev/X11/
  KMSDRM/PulseAudio/PipeWire off; Ally dev image `0.3.30` slot b (spec `05b35b2…`, shell `ef18772…`).
- **S105/S106 done:** `sdk/frameworks/sdl3` (SDL3 3.4.20 + closure + cglm 0.9.7 + `playos-sdl.pc`),
  Meson cross file, `templates/sdl3-game`, `smoke.sh`/`validate-templates.sh`; `playos_sdl` bridge
  tests + emulator/Ally validation. `export-sdk.sh` links the GCC LTO plugin into
  `toolchain/lib/bfd-plugins` (S107 follow-up; `smoke.sh` asserts LTO archive/link).
- **S107 done:** `playos-tools/ports/taisei/` pins v1.4.6 (`5bfc9b8…`) + 3 submodules, patches
  (0001 fullscreen, 0002 bridge/lifecycle), SDK-only Meson/musl build (`gl33`, LTO, relocatable +
  package_data, `allocator=libc`), 201 MiB bundle with one `libSDL3.so.0` + `libplayos.so.0`,
  two-build identical; Ally 1080p title frame/ALSA/storage.
- **S108 done (`playos-tools` `4d6c49b`):** bridge wired into Taisei; controller-only menus/gameplay
  via libplayos; BACKGROUND/SUSPEND audio+logic pause; FOREGROUND/RESUME; TERMINATE ~0.42 s / SIGTERM
  ~0.4 s exit 0; two-profile storage (`default`/`u5`) with persistence; 59.98 fps p50/p95/p99 17 ms;
  boot-to-`GameSurfaceReady` ~1.0 s; `docs/sdl3-porting.md` playbook; MODULES/Recipe 22/G-051.

## Port architecture

```
upstream SDL3 game ──(patches: playos_sdl wiring, PlayOS fullscreen)──▶ SDK musl binary
       │  Meson dependency: sdl3, playos-sdl (Requires sdl3+playos)
       ▼
ports/<game>/build.sh ─▶ bundle: manifest.json, bin/game wrapper (env + execv), game binary,
                         data/ assets, COPYING.txt, assets/icon.png
       ▼
/data/games/<id>/ ─▶ init sandbox (uid 1001, Landlock, seccomp)
       │
       ├─ libplayos input (evdev) ─▶ playos_sdl_update() ─▶ SDL virtual gamepad ─▶ game SDL_Gamepad
       ├─ PLAYOS_LIFECYCLE_FD ─▶ playos_sdl_update() ─▶ callback (BACKGROUND pause, TERMINATE)
       ├─ PLAYOS_SAVE_PATH/CACHE_PATH ─▶ wrapper TAISEI_* / XDG env
       └─ Wayland xdg_toplevel (compositor output-sized; no xdg fullscreen state)
```

## Taisei worked example

- Build recipe: `playos-tools/ports/taisei/` (`VERSION.lock`, `build.sh`, `patches/`, `wrapper/game.c`,
  `manifest.json`, `assets/icon.png`, `README.md`).
- Patch 0001 (`0001-video-playos-wayland-fullscreen.patch`): `SDL_WINDOW_RESIZABLE` on
  `PLAYOS_GAME_ID` + Wayland so SDL accepts the output-sized configure; output-sized window counts as
  fullscreen (`Created a new window: 1920x1080 (fullscreen)`).
- Patch 0002 (`0002-playos-sdl-bridge-and-lifecycle.patch`): `playos_sdl_preinit` before `init_sdl`,
  `playos_sdl_init` after `gamepad_init`, `playos_sdl_update` at top of `eventloop_run` (background
  skip + 20 ms sleep), lifecycle callback + `audio_set_suspended` (SDL device pause/resume), shutdown
  before `gamepad_shutdown`; `meson.build` dependency `playos-sdl`.
- Build flags: `-Dallocator=libc`, LTO enabled, `-Ddefault_library=shared -Dkoishi:default_library=static`,
  gl33 only, relocatable + package_data, release/strip; NEEDED allowlist includes `libSDL3.so.0` and
  `libplayos.so.0`.
- Verified evidence: controller-only menu -> difficulty -> character -> gameplay, pause menu, overlay
  BACKGROUND/RESUME, MODE stripped, two-profile storage, perf/startup, clean TERMINATE/SIGTERM; see
  `Sprint-108.md` Result and `docs/sdl3-porting.md`.

## Verification matrix

| Layer | Evidence |
|---|---|
| Host/SDK | `ports/taisei/build.sh` static checks, two clean builds identical; `smoke.sh` LTO + SDK checks. |
| Ally | S104 dev image slot b 0.3.30; clean-layout uinput pad + KEY_PROG1 keyboard; screenshots `/tmp/taisei-{nav1,char2,gameplay-clean,pause-clean3,game-overlay}.png`; `playos-dev perf` game entry 59.98 fps; init timestamps 1.004 s to `GameSurfaceReady`; TERMINATE 0.42 s / SIGTERM 0.4 s. |
| Emulator | Not re-run for S108; S107 PASS with 1 GiB OOM at ~34 s and no devd/SSH/input/ALSA — documented limitation, not an input/lifecycle gate. |

## Traps and known gaps

- **PlayOS fullscreen:** compositor does not advertise xdg fullscreen; `SDL_GetWindowFlags()` never
  shows fullscreen. Use G-050 / patch 0001 pattern.
- **devd synthetic pad:** registers `BTN_TL2`/`BTN_TR2`, shifting DB button indices (START becomes L3).
  Unbind the built-in `1-2:1.0` xpad and use an exact-layout uinput pad for controller tests (G-051).
- **Input helpers:** devd `input` has no `KEY_PROG1`; build a small uinput keyboard helper for overlay
  tests. `playos-dev perf` top-level is the shell scene; read `games[]` for the running game (G-051).
- **Storage paths:** Taisei eagerly calls `SDL_GetPrefPath` in the default argument of
  `TAISEI_STORAGE_PATH`, creating an empty `<save>/taisei` directory; harmless, inside the profile save.
- **Optional resources:** upstream v1.4.6 lacks `res/shader/global.pp` and `res/config.default`; VFS
  errors are non-fatal. `/usr/share/libdrm/amdgpu.ids: Permission denied` is non-fatal.
- **SUSPEND:** S97 (Ally suspend/S0i3) is specified, not implemented; the code path handles
  SUSPEND/RESUME but hardware suspend is parked.
- **Parked:** human audio feel, physical controller feel, full playthrough/soak, in-game replay/
  screenshot artifact generation, production image, emulator input (also SDL3 gamepad/audio on
  hardware, S138 row); bridge parity limits (rumble/identity/hotplug/fullscreen) are tracked in
  [`MATURITY/sdk.md`](../MATURITY/sdk.md) SDK-10 and the SDK roadmap placeholders.

## Where to change what

| Task | File / owner |
|---|---|
| Generic SDL3 porting procedure / checklist | `playos-tools/docs/sdl3-porting.md` |
| Taisei build, patches, wrapper, bundle | `playos-tools/ports/taisei/` |
| SDL3 framework export + `playos_sdl` bridge | `playos-refdistro/scripts/export-sdk.sh`, `playos-tools/sdk/frameworks-src/playos-sdl/` |
| Image SDL3 runtime | `playos-refdistro/br2-external/package/playos-sdl3`, defconfigs |
| Porting recipe / traps | `playos-memorymap/RECIPES/22-sdl3-porting.md`, G-050/G-051 |

## Read next

- `playos-tools/docs/sdl3-porting.md`
- `playos-spec/src/sprints/Sprint-104.md`–`Sprint-108.md`
- `playos-spec/src/game-window-contract.md`, `playos-spec/src/security-model.md`
