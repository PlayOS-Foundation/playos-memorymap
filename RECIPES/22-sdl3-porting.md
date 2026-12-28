# 22 — Port an SDL3 game to PlayOS with the SDK

> **trigger** "port an SDL3 game", "SDL3 porting playbook", "wire playos_sdl into an upstream game", "controller-only SDL3 port" ·
> **last-verified** 2026-12-25 (Sprint 108) ·
> **danger** low on host; Ally deploy replaces `/data/games/<id>` (keep `.old` until verified)

**Preconditions** — exported SDK from an S104+ image (`sdk/frameworks/sdl3`, `playos-sdl.pc`,
SDK musl toolchain), Meson >= 1.10 + Python zstd/ninja/git/host pkg-config, and for runtime the S104
dev image on the Ally with SSH + `playos-dev`. Read `playos-tools/docs/sdl3-porting.md` and
`playos-spec/src/game-window-contract.md`; use `ports/taisei/` as the worked example.

**Steps**

1. Pin upstream tag/commit/submodules in `ports/<game>/VERSION.lock`; fetch into a cache outside git.
   Scaffold `ports/<game>/{build.sh,patches/,wrapper/,manifest.json,assets/icon.png,README.md}`.
2. Patch the upstream Meson build to `dependency('playos-sdl', required: true)`; configure with the
   SDK cross file (absolute host pkg-config), `--wrap-mode=nofallback`, `gl33` only, relocatable +
   package_data, release/strip (`ports/taisei/build.sh` is the template).
3. Patch the game lifecycle/input: `playos_sdl_preinit` before SDL init, `playos_sdl_init` after
   `SDL_INIT_GAMEPAD`, `playos_sdl_update()` once per frame before logic/event polling, lifecycle
   callback (BACKGROUND/SUSPEND pause+mute, FOREGROUND/RESUME restore, TERMINATE via SDL quit/SIGTERM),
   `playos_sdl_shutdown` before `SDL_Quit` while joystick subsystem is up. Treat output-sized windows
   as fullscreen on Wayland with `PLAYOS_GAME_ID` (G-050/patch 0001 pattern).
4. Write the static-musl `bin/game` wrapper mapping `PLAYOS_SAVE_PATH`/`PLAYOS_CACHE_PATH`/game dir to
   the game's env, SDL hints, `xkb` dir and `execv` (no shell/fork); build with `-s`.
5. Add `libplayos.so.0` to the build.sh NEEDED allowlist (and assert one `libSDL3.so.0`); validate
   manifest id == dirname, versions, icon, permissions; build twice and diff build-info.
6. Deploy with the `device-debug` SSH-tar recipe in `playos-skills`, keeping `.old` until verified then removing it;
   run controller-only + lifecycle + two-profile storage + perf/startup + sandbox checks per
   `docs/sdl3-porting.md` §5; record evidence and park human checks.
7. Publish the generic playbook updates (`playos-tools/docs/sdl3-porting.md` + port README) and
   memorymap feature/recipe/gotchas/STATUS; no image/Buildroot/`versions.lock` change.

**Success signal** — build.sh rc=0 with two identical builds; bundle manifest/NEEDED/musl valid;
Ally: shell lists the game, controller-only menu -> gameplay, pause, overlay BACKGROUND/RESUME with
audio suspend/resume, TERMINATE/SIGTERM exit 0 ≤2 s, per-profile storage distinct/persistent, perf +
boot-to-first-frame recorded, no unexpected sandbox denials.

**Known failures**

- Fullscreen log says windowed / 800x600 → compositor does not advertise xdg fullscreen; see G-050.
- Controller input absent or START acts as L3 → built-in xpad still bound or using devd synthetic pad
  (extra BTN_TL2/TR2 shifts DB indices); unbind `1-2:1.0` and use a clean-layout uinput pad (G-051).
- `games list` shows the game twice → `/data/games/<id>.old` still present; remove after verification.
- `playos-dev perf` shows ~1 fps/users scene → read the running game entry under `games[]` (G-051).
- In-game screenshots/replays absent from `saves/<id>/screenshots|replays` → Taisei's screenshot hotkey
  is keyboard-only and replays save at stage end; directories exist; park artifact generation.

**Evidence** — record build-info diff, NEEDED/musl checks, Ally screenshots (menu/gameplay/pause/
overlay), lifecycle and audio log lines, init timings, `playos-dev perf` game entry, profile paths +
hashes, sandbox fd audit, and parked human checks.
