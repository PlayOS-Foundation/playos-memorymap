# 21 — Build the Taisei SDK port and PlayOS game bundle

> **trigger** "build Taisei", "ports/taisei", "SDK-only game port", "Taisei opens 800x600 windowed instead of fullscreen" ·
> **last-verified** 2026-12-25 (Sprint 107) ·
> **danger** low on host; the Ally deploy replaces `/data/games/org.taisei-project.taisei` (keeps `.old`)

**Preconditions** — an exported SDK from an S104 image (`playos-refdistro/scripts/export-sdk.sh output/ally`)
with `sdk/frameworks/sdl3`; host Meson >= 1.10, Python with `compression.zstd`/`backports.zstd`, ninja, git and a
host `pkg-config` that does not inject a sysroot (for Buildroot host tools use
`PATH=playos-refdistro/output/ally/host/bin:$PATH`; the Buildroot `pkg-config` wrapper is skipped by `build.sh`).
For the Ally: the S104 dev image (SDL3 libs; bundle 0.3.30 slot b or newer) and SSH + `playos-dev`. There is no
`playos-dev` game-install command — deploy with the `device-debug` SSH-tar recipe in `playos-skills`. Upstream is cached in
`~/.cache/playos-taisei/src` (override `PLAYOS_TAISEI_CACHE`); `ports/taisei/out/` is gitignored.

**Steps**

```sh
cd /home/nikmes/playos
PB=playos-refdistro/output/ally/host/bin

# 1. SDK-only build (fetches/verifies v1.4.6 + submodules, applies patches, validates bundle)
PATH="$PB:$PATH" playos-tools/ports/taisei/build.sh
# bundle: playos-tools/ports/taisei/out/org.taisei-project.taisei/
# evidence: playos-tools/ports/taisei/out/org.taisei-project.taisei.build-info.txt
# rebuild and diff the build-info file list/NEEDED for the two-build check
cp playos-tools/ports/taisei/out/org.taisei-project.taisei.build-info.txt /tmp/taisei-1.txt
PATH="$PB:$PATH" playos-tools/ports/taisei/build.sh
diff -u /tmp/taisei-1.txt playos-tools/ports/taisei/out/org.taisei-project.taisei.build-info.txt

# 2. Optional emulator smoke (headless, software GL slow; no devd/SSH/screenshots)
cd playos-refdistro
bash scripts/emulator-run.sh --game-dir ../playos-tools/ports/taisei/out/org.taisei-project.taisei \
  --game-id org.taisei-project.taisei --keep

# 3. Ally: deploy via SSH-tar (stop the game first; keeps .old)
cd /home/nikmes/playos
ID=org.taisei-project.taisei
tar -C playos-tools/ports/taisei/out -cf - "$ID" | ssh root@<ally-ip> "
  set -e; cd /data/games
  rm -rf $ID.new; mkdir -p $ID.new
  tar -C $ID.new --strip-components=1 -xf -
  rm -rf $ID.old; [ ! -d $ID ] || mv $ID $ID.old
  mv $ID.new $ID; chmod -R a+rX $ID; chmod 755 $ID/bin/game $ID/taisei"

# 4. Launch and inspect
P="python3 playos-tools/tools/playos-dev/playos_dev.py --host <ally-ip>"
$P games list
$P games launch $ID
$P shot --out /tmp/taisei.png
$P logs game:$ID --lines 120
grep -E "Resource path|Storage path|Cache path|Created a new window|Taisei v|Using driver|Audio subsystem" \
  /data/log/game-$ID-stderr.log        # via ssh root@<ally-ip>
$P games terminate $ID                 # expect init exited code=0 signal=0, Saved config/progress
```

- **Remove `<id>.old` after verification:** the devd `games list` scan also reads `/data/games/<id>.old/manifest.json`
  and lists the same game twice; `rm -rf /data/games/<id>.old` once verified.
- **Build traps:** keep `--wrap-mode=nofallback`, `-Dallocator=libc`, LTO enabled (requires the current SDK export with `toolchain/lib/bfd-plugins/liblto_plugin.so`),
  `-Ddefault_library=shared -Dkoishi:default_library=static`; the patched copy gets `.VERSION=1.4.6` so
  `git describe --dirty` does not change the version. The cross file must point at the host `pkg-config`.
- **Fullscreen:** the PlayOS compositor sizes xdg_toplevels to the output without advertising xdg fullscreen
  state. The S107 patch adds `SDL_WINDOW_RESIZABLE` on PlayOS/Wayland and treats an output-sized window as
  fullscreen; do not expect `SDL_GetWindowFlags()` to carry `SDL_WINDOW_FULLSCREEN`.
- **Path/INFO evidence:** `TAISEI_LOGLVLS_CONSOLE=+I` and `TAISEI_LOGLVLS_STDERR=+I` in the wrapper make Taisei's
  pre-log-file `Resource/Storage/Cache path` lines reach `/data/log/game-<id>-stderr.log`.

**Success signal** — `build.sh` rc=0 with `taisei version: 1.4.6; sdl3: 3.4.20 from .../frameworks/sdl3/...`,
bundle ~201 MiB, NEEDED only image/SDK libs (one `libSDL3.so.0`), two build-info files identical; Ally log shows
`Taisei v1.4.6 release`, `Created a new window: 1920x1080 (fullscreen)`, `Using driver 'alsa'`, Resource/Storage/
Cache paths under the game dir and `/data/profiles/<profile>/{saves,cache}/<id>`; screenshot shows the 1080p title
menu; `games terminate` exits code 0 and saves config/progress.

**Known failures**

- `game embeds a host/build path` from build.sh → the wrapper was built unstripped; the musl CRT debug string
  contains the Buildroot path. Compile `bin/game` with `-s` (build.sh does).
- `Taisei version resolved to '1.4.5'` or `1.4.6-dirty-HEAD` → fetch the git tag (not a tarball), and for a
  patched copy create `.VERSION=1.4.6` (build.sh does).
- `cglm/types.h: No such file` with a double sysroot prefix → Buildroot's host `pkg-config` wrapper was used;
  point the cross file at `/usr/bin/pkg-config` or another host pkg-config.
- `ar: plugin needed to handle lto object` then undefined references (`log_parse_levels`, `SDL_RWFromFP`) → an
  older SDK export lacked the LTO plugin link; re-export (`export-sdk.sh` now links
  `toolchain/lib/bfd-plugins/liblto_plugin.so`; `smoke.sh` asserts it) or set `-Db_lto=false` (Taisei does).
- `CMake binary for host machine is cached as not found` under `mimalloc` → keep `-Dallocator=libc`.
- `Created a new window: 800x600 (windowed)` → fullscreen patch missing or `PLAYOS_GAME_ID` not visible.
- `res/shader/global.pp` / `res/config.default` VFS errors are non-fatal upstream optional resources (absent from
  the v1.4.6 tree).

**Evidence** — record `build-info.txt` (tool versions, file list/sizes, NEEDED of `taisei` and `bin/game`),
two-build diff, Ally `playos-dev` launch/shot/logs, `/proc/<taisei-pid>/{exe,fd,status,environ}` checks, save/cache
tree and terminate exit code; optional emulator run log + kept `/tmp/playos-emulator.*` data disk.
