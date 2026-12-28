# 20 — Build and validate an SDL3 game on PlayOS

> **trigger** "validate an SDL3 game", "playos_sdl bridge", "virtual gamepad", "R3 instead of MODE", "SDL_Init failed: Failed to create XKB context" ·
> **last-verified** 2026-12-25 (Sprint 106) ·
> **danger** low on host/emulator; on the Ally it deploys to `/data/games` and uses `playos-dev`

**Preconditions** — an exported SDK from a S104 image (`make ally-build` then
`scripts/export-sdk.sh output/ally`), `templates/sdl3-game/` and
`sdk/frameworks-src/playos-sdl/` present, Meson >= 1.0 (system 1.3.2 works for the starter),
and for Ally runs the dev image with SDL3 libs (S104 bundle `0.3.30` slot b or newer; devd
present). Use the host CLI through `python3 playos-tools/tools/playos-dev/playos_dev.py
--host <ally-ip>` — there is no `playos-dev` on `PATH` in this workspace.

**Steps**

```sh
# 1. Pure-logic bridge tests (host gcc, no SDL3/libplayos link) + SDK checks
cd /home/nikmes/playos/playos-tools
sdk/scripts/test-playos-sdl.sh
PLAYOS_SDK=$PWD/sdk sdk/scripts/smoke.sh
PLAYOS_SDK=$PWD/sdk sdk/scripts/validate-templates.sh

# 2. Device / emulator build (Meson auto-detected; .playos-cross.ini has no sys_root)
PLAYOS_SDK=$PWD/sdk sdk/scripts/build-device.sh templates/sdl3-game /tmp/sdl3-build

# 3. Emulator run (headless; emulator image has no devd/SSH/screenshots/ALSA)
PLAYOS_SDK=$PWD/sdk sdk/scripts/build-emulator.sh templates/sdl3-game /tmp/sdl3-emu \
  --keep --timeout 90
# kept work dir printed as "==> Kept: /tmp/playos-emulator.XXXX":
W=/tmp/playos-emulator.XXXX
cp --reflink=auto "$W/playos-data.img" /tmp/data.img && e2fsck -fy /tmp/data.img
debugfs -R "cat /log/game-com.example.template-sdl3-game-stderr.log" /tmp/data.img | tr -d '\0'
debugfs -R "cat /log/compositor-stderr.log" /tmp/data.img | tr -d '\0' | tail -20

# 4. Ally: deploy via the `device-debug` SSH-tar recipe in `playos-skills` (no playos-dev game install)
P="python3 /home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py --host <ally-ip>"
ID=com.example.template-sdl3-game
mkdir -p /tmp/payload/bin /tmp/payload/assets
cp /tmp/sdl3-build/game /tmp/payload/bin/game
cp templates/sdl3-game/manifest.json /tmp/payload/
cp templates/sdl3-game/assets/icon.png /tmp/payload/assets/
tar -C /tmp/payload -czf - . | ssh root@<ally-ip> \
  "rm -rf /data/games/$ID.new && mkdir -p /data/games/$ID.new && tar -xzf - -C /data/games/$ID.new && chmod -R a+rX /data/games/$ID.new && { [ ! -d /data/games/$ID ] || mv /data/games/$ID /data/games/$ID.old; } && mv /data/games/$ID.new /data/games/$ID"
$P games list
$P games launch $ID
$P logs game:$ID --lines 120
$P shot --out /tmp/sdl3.png
$P input attach
$P input button SOUTH 1 --kind gamepad     # A toggles the accent; log button=0 down
$P input button SOUTH 0 --kind gamepad
$P input axis LEFT_X 32767 --kind gamepad  # log axis=0 value=32767
$P input axis LEFT_X 0 --kind gamepad
$P input axis LEFT_TRIGGER 255 --kind gamepad  # gamepad axis=4 value=32767
$P input axis LEFT_TRIGGER 0 --kind gamepad
$P input button EAST 1 --kind gamepad      # B exits: log button=1 down + exit line
$P input button EAST 0 --kind gamepad
$P games terminate $ID                     # or TERMINATE: exit code 0 in ~150 ms
```

- **Reserved button test needs a clean device layout:** devd's uinput gamepad registers
  `BTN_TL2`/`BTN_TR2`, which shifts SDL's DB button indices and makes `MODE` enumerate as
  `rightstick:b10` (R3). Use a minimal uinput device with the Xbox 360 key set
  (`SOUTH,EAST,NORTH,WEST,TL,TR,SELECT,START,MODE,THUMBL,THUMBR` + `ABS_X/Y/RX/RY/Z/RZ/HAT0X/Y`),
  or temporarily unbind the built-in xpad (`echo 1-2:1.0 >
  /sys/bus/usb/drivers/xpad/unbind`; rebind after). `BTN_MODE` must produce **no** bridge
  `buttons=` change/gamepad event (reserved stripped; bridge omits GUIDE).
- **Overlay/BACKGROUND:** the compositor intercepts reserved **keyboards** only; inject
  `KEY_PROG1` (Ally Home alias) from a uinput keyboard device to open/close the overlay and
  observe `[lifecycle] event: BACKGROUND` / `FOREGROUND`.
- **Per-profile storage:** switch with a trusted-IPC helper (`SetActiveProfile` on
  `/run/playos/control.sock`; `playos-dev` has no profile-switch command), launch, and check
  the log's `xdg_data=/data/profiles/<profile>/saves/<id>` and the created `saves/<id>/xkb`
  + `cache/<id>` directories.

**Success signal** — `playos_sdl tests: ok`; `smoke: ok`; `templates: ok (... sdl3-game
device)`; `emulator run PASSED`; game log has `drivers video=wayland audio=alsa`,
`window 1920x1080 gl=3.3 ...`, `virtual gamepad attached ... SDL joysticks=1`,
`virtual gamepad opened via SDL_OpenGamepad`, controller button/axis events, `lifecycle
event: FOREGROUND`/`BACKGROUND`, and `exit ... after N frames`; compositor logs
`foreground GAME_STARTING -> GAME_FOREGROUND` and `fps ... game=120`.

**Known failures**

- `SDL_Init failed: Failed to create XKB context` → bridge must create `$XDG_CONFIG_HOME/xkb`
  (images have no `/usr/share/X11/xkb`); ensure `playos_sdl_preinit()` ran first.
- `SDL_Gamepad` buttons never change / no `SDL_EVENT_GAMEPAD_*` → initialized
  `SDL_INIT_JOYSTICK` only; use `SDL_INIT_GAMEPAD`.
- Game receives no joystick events while foreground → missing
  `SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1` (PlayOS doesn't hand games keyboard focus).
- PlayOS compositor jumps `GAME_STARTING -> SHELL_FOREGROUND` when the window maps → SDL
  recreated the window because explicit 3.3 `SDL_GL_*` attributes conflicted with
  `SDL_CreateRenderer("opengl")` (2.1); use `SDL_GL_CreateContext` for gl33.
- Shell/overlay exit 1 with `eglGetDisplay failed` on emulator/QEMU/Intel → `mesa3d` was
  built before GLVND/GLX was enabled; `mesa3d-dirclean` + rebuild (see G-044), then rerun
  `check-sdl-framework.sh` (now asserts `libEGL_mesa`/`libGLX_mesa`/`50_mesa.json`).
- `playos-dev input button MODE` shows `gamepad button=8` (R3) → devd uinput DB index shift
  above; not a bridge bug.

**Evidence** — record `test-playos-sdl.sh`/`smoke.sh`/`validate-templates.sh` output,
`/tmp/playos-emulator.XXXX` kept logs (game + compositor), Ally `playos-dev` logs/screenshots,
profile paths, and any non-fatal Landlock denials (e.g. `/usr/share/libdrm/amdgpu.ids:
Permission denied` is non-fatal).
