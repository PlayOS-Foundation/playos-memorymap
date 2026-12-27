# 23 — Port a PSP/Vita raylib sample to PlayOS (same directory)

> **trigger** "port this PSP sample to PlayOS", "same directory PlayOS build", "raylib sample ROG Ally", "build this PSP game with the PlayOS SDK" ·
> **last-verified** 2026-12-26 (Sprint JC-A1 `psp_2d_jungle_cave`) ·
> **danger** none (manual `/data/games` staging only; do not flash/re-image without authorization)

**Preconditions** — `PLAYOS_SDK=/home/nikmes/playos/playos-tools/sdk` exported and `playos doctor`
ok; a raylib/PSP sample source tree with a shared `main.c` (the PlayOS build lives at the same
directory root, no separate source base/folder); host has a display or `xvfb-run` for desktop
runs; for the Ally: dev image reachable over SSH with `playos-devd` (`playos-dev` CLI path
`/home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py`).

**Steps**

```sh
S=<sample-dir>; export PLAYOS_SDK=/home/nikmes/playos/playos-tools/sdk
export PATH="$PLAYOS_SDK/bin:$PATH"; cd "$S"

# 1. Root CMakeLists.txt (from sdk/templates/raylib-game) with sources main.c + compat/light2d/counters
#    shims, include ${PLAYOS_INCLUDE_DIR}, sample root, vita/include (shared light2d header),
#    ../../../profile (psp_selfreport.h); target_compile_definitions: CAVE_PLAYOS=1, FRAMES, VSYNC,
#    CAVE_LIGHTS, CAVE_LIGHT_DOWNSCALE, CAVE_PLAYOS_DEVICE (non-desktop), CAVE_TEST/TITLE_TEST only
#    when ON, CAVE_FIXED_SEED; output bin/game. Config/options table: memory-map RECIPES/17 + sample
#    docs/memory-map.md §4.9.
# 2. manifest.json at sample root: id com.playos.sample-<name>, executable bin/game, api_version 1,
#    graphics gles3, architecture x86_64; copy the existing icon to assets/icon.png (shell loads
#    <game>/assets/icon.png).
# 3. playos_compat.{h,c}: PSP_* no-op/text-cache shims, camera scaling (scale=min(w/480,h/272),
#    letterbox offset, world offset centre, zoom*scale), storage saves path, startup log, signals,
#    pacing (device platform_playos_set_frame_pacing(VSYNC,60)+SetTargetFPS(0), desktop SetTargetFPS).
# 4. rlpsp_light2d_playos.c: 240x136 LoadRenderTexture, 64x64 falloff (white RGB, alpha (1-d)^2),
#    ADDITIVE into RT, then EndTextureMode -> BeginMode2D(screen camera) -> BLEND_MULTIPLIED with a
#    negative-height source rect; additive fallback; LIGHT2D log.
# 5. main.c CAVE_PLAYOS guards: headers/includes, save load/store (storage API + atomic_write),
#    makeCaveCam, main init (SetExitKey(KEY_NULL), signals, pacing, startup log), loop condition
#    (FRAMES + quit flag + WindowShouldClose), lifecycle handler in main.c (poll, log, SUSPEND
#    saves, BACKGROUND/SUSPEND pause sim + audio, foreground resumes, TERMINATE sets quit) with
#    background cheap frame + EndDrawing + WaitTime(0.05) freezing frame/t, draw-block screen
#    camera wrapping, PlayOS hint/credit labels, unload + CloseWindow + return 0. No mid-frame
#    PollInputEvents; no canvas RT.
# 6. Build + validate:
playos validate .
playos build . --profile device --variant es3 --build-dir build-playos-device
playos build . --profile desktop            --build-dir build-playos-desktop
"$PLAYOS_SDK/scripts/build-device.sh" . build-playos-capture -DCAVE_TEST=ON -DCAVE_FRAMES=600 -DCAVE_FIXED_SEED=0x5EED1234u
xvfb-run -a -s "-screen 0 1024x768x24" ./build-playos-desktop-capture/bin/game   # CAVE_TEST log
# 7. Emulator boot check (QEMU/TCG, schema/boot only):
PLAYOS_REFDISTRO=/home/nikmes/playos/playos-refdistro \
  "$PLAYOS_SDK/scripts/build-emulator.sh" . build-playos-emulator --timeout 150
# 8. Ally: S94 deploy on a dev image with new playos-devd, else manual ustar staging:
#    playos deploy . --host $ALLY --build-dir build-playos-device --json
PAY=build-playos-device/game-payload; rm -rf "$PAY"; mkdir -p "$PAY/bin" "$PAY/assets"
cp manifest.json "$PAY/"; cp build-playos-device/bin/game "$PAY/bin/game"; cp assets/icon.png "$PAY/assets/icon.png"
PYTHONPATH="$PLAYOS_SDK/py" python3 -c 'from playos_cli.deploy import make_ustar; make_ustar("'"$PAY"'", "/tmp/game.tar")'
ssh root@$ALLY "rm -rf /data/games/<id>.new && mkdir -p /data/games/<id>.new"
ssh root@$ALLY "tar -C /data/games/<id>.new -xf -" < /tmp/game.tar
ssh root@$ALLY "chmod -R a+rX /data/games/<id>.new; rm -rf /data/games/<id>.old; mv /data/games/<id> /data/games/<id>.old; mv /data/games/<id>.new /data/games/<id>"
python3 /home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py --host $ALLY games launch <id>
# 9. Device checks: logs game:<id>, playos-dev shot --out /tmp/shot.png, perf (games[] entry),
#    input attach / axis DPAD_Y / button SOUTH / WEST / EAST; overlay via KEY_PROG1 uinput helper
#    with xpad unbound; terminate via playos-dev games terminate (SIGTERM); restore xpad/build.
```

**Success signal** — `playos validate .` ok; `file build-playos-device/bin/game` shows
`ld-musl-x86_64.so.1`; desktop/Ally logs show `CAVE playos api=1 … window=1920x1080`,
`LIGHT2D target … ready=1 fallback=0`, audio line, `FRAME n fps 60`, fixed-seed `CAVE_TEST` shared
lines identical desktop vs Ally, `STATS frames=600 … fps≈60`, `DONE frames 600` +
`CAVE shutdown complete`; PSP-preprocessed source has 0 PlayOS tokens and PSP build 0 warnings.

**Known failures**

- `playos deploy` → `not_a_dev_device`: devd on `0.3.49` predates S94 `games_deploy`; use manual
  ustar staging + `playos-dev games launch` (or rebuild the dev image, owner approval).
- `SetTargetFPS(60)` gives ~55 fps on Ally → use `platform_playos_set_frame_pacing(VSYNC,60)` +
  `SetTargetFPS(0)` on device (G-053).
- Lightmap mirrored or disappears → RT flip (negative-height source rect), single-level
  `BeginTextureMode`, re-apply screen camera after `EndTextureMode` (G-052).
- Backgrounded game killed / never resumes → keep `EndDrawing()` and freeze `frame`; TERMINATE
  must save and exit (G-052).
- `TakeScreenshot` "could not be saved" → it prefixes the read-only game cwd; use `playos-dev shot`.
- Virtual pad `DPAD_*` buttons ignored / pad not seen → use `DPAD_Y`/`DPAD_X` axes, `input attach`
  before launch, unbind xpad `1-2:1.0` temporarily (G-054).
- `CAVE_TEST`/`TITLE_TEST` active in a normal build → do not pass `=0`; define only when ON.

**Evidence** — record in the sample sprint (`docs/sprint-002-…`) and evidence archive: device
image version + instance, build logs, `CAVE_TEST`/`TITLE_TEST` logs desktop vs Ally, `STATS`/
`playos-dev perf` numbers, screenshots (`playos-dev shot`) + luminance/scale probes, save path
roundtrip, PSP preprocessed token count, and links to `08-gotchas.md` G-052..G-054.
