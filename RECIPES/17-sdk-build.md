# 17 — Export and use the PlayOS SDK (layered core + optional raylib)

> **trigger** "build a game with the SDK", "export-sdk", "pkg-config playos", "sdk-reference build", "raylib framework", "build-device/build-desktop/build-emulator" ·
> **last-verified** 2026-12-18 (Sprint 59 templates + shader helper) ·
> **danger** none

**Preconditions** — a completed Ally Buildroot output (`playos-refdistro/output/ally`, or pass
another output path) and host prerequisites installed by
`playos-refdistro/scripts/setup-ubuntu.sh`: `pkg-config`, `wayland-scanner`
(`libwayland-bin`), `wayland-protocols`, `libwayland-dev`, Mesa EGL/GLES/GL (`libegl1-mesa-dev`,
`libgles2-mesa-dev`, `libgl-dev`), `libvulkan-dev`, `libasound2-dev`, `glslang-tools` (host SPIR-V compiler
for the shader helper), and for the desktop raylib Wayland backend `libdecor-0-dev` +
`libxkbcommon-dev`.

**Steps**

```sh
# 1. Populate the SDK from the Buildroot output (idempotent; preserves cmake/pkgconfig/playos.pc/scripts)
cd /home/nikmes/playos/playos-refdistro
scripts/export-sdk.sh output/ally

# 2. Verify the export: isolated pkg-config, sdk-reference device+desktop, raw WSI samples
export PLAYOS_SDK=/home/nikmes/playos/playos-tools/sdk
"$PLAYOS_SDK/scripts/smoke.sh"

# 3. Build any sample/game (window source is identical across profiles)
cd /home/nikmes/playos/playos-samples/<sample>
"$PLAYOS_SDK/scripts/build-device.sh" . /tmp/build-device
"$PLAYOS_SDK/scripts/build-desktop.sh" . /tmp/build-desktop

# 4. Device build with extra CMake options (e.g. raw GL 4.6 client mode)
"$PLAYOS_SDK/scripts/build-device.sh" ../gl-wsi-demo /tmp/build-gl46 -DPLAYOS_GL_API=gl46

# 5. Emulator profile (device musl build booted in QEMU; needs `make emulator-build` once)
PLAYOS_REFDISTRO=/home/nikmes/playos/playos-refdistro \
  "$PLAYOS_SDK/scripts/build-emulator.sh" . /tmp/build-emu --timeout 200

# 6. pkg-config (core is platform-only; raylib is an optional framework)
PKG_CONFIG_LIBDIR="$PLAYOS_SDK/pkgconfig" PKG_CONFIG_PATH= \
  pkg-config --cflags --libs playos egl glesv2 gl vulkan wayland-client wayland-egl alsa wayland-protocols
# ES3 default framework
PKG_CONFIG_PATH="$PLAYOS_SDK/frameworks/raylib/pkgconfig" \
  pkg-config --cflags --libs raylib-playos
# Desktop GL 4.3 framework variant
PKG_CONFIG_PATH="$PLAYOS_SDK/frameworks/raylib/pkgconfig" \
  pkg-config --cflags --libs raylib-playos-gl43

# 7. Starter templates (7 build checks; smoke.sh runs this automatically)
"$PLAYOS_SDK/scripts/validate-templates.sh"

# 8. Vulkan shader helper (host-only): PlayOSShaders.cmake compiles GLSL -> SPIR-V
#    via glslangValidator -V --target-env vulkan1.3; see templates/vulkan-wsi/CMakeLists.txt
cd /home/nikmes/playos/playos-tools/templates/vulkan-wsi
"$PLAYOS_SDK/scripts/build-device.sh" . /tmp/build-vk
ls /tmp/build-vk/resources/tri.vert.spv /tmp/build-vk/resources/tri.frag.spv
```

Layout reference: `sdk/include` + `sdk/lib` + `sdk/pkgconfig` + `sdk/share/wayland-protocols`
are Platform Core; `sdk/desktop/install` is the host `libplayos` shim;
`sdk/frameworks/raylib/{include,lib,pkgconfig}` is the device raylib 6.0 framework with two
variants — `libraylib.so.600` / `raylib-playos.pc` (ES3 default, S54 shader translation) and
`libraylib-gl43.so.600` / `raylib-playos-gl43.pc` (desktop GL 4.3 core, native GLSL 330; GL
loaded via GLAD/`eglGetProcAddress`, no `libGL`/`libGLESv2` NEEDED) — and
`sdk/frameworks/raylib/desktop` is the host raylib. Starter templates live in
`playos-tools/templates/{gl-wsi,vulkan-wsi,raylib-game}`; the host SPIR-V helper is
`sdk/cmake/PlayOSShaders.cmake`; validation is `sdk/scripts/validate-templates.sh`.
Generated dirs are gitignored; never hand-edit them. Documentation: `playos-tools/docs/sdk.md`
and `playos-tools/docs/graphics.md` (capability matrix, limits, framework-porting guide).

**Success signal** — `export-sdk.sh` prints core/framework inventory and `SDK ready at ...`;
`smoke.sh` ends `smoke: ok (...)` and `validate-templates.sh` ends `templates: ok (...)`; `file /tmp/build-device/bin/game` reports
`interpreter /lib/ld-musl-x86_64.so.1`; raw device binaries show no `libraylib` in
`readelf -d`.

**Known failures** — `pkg-config` resolving a non-SDK prefix means a stale `.pc` (all core pcs
must use `prefix=${pcfiledir}/..`); host `wayland-scanner` missing aborts xdg-shell
generation; desktop raw builds fail without host Mesa/Vulkan/Wayland dev packages; desktop
raylib X11-only warning means `libdecor-0-dev` is missing; QEMU on a host without KVM falls
back to TCG and needs a longer `--timeout` (200 s passed for `gl-wsi-demo`); a GL43 raylib
pointer crash at IP 0 means `rlLoadExtensions` must be called before any `rl*`/GL call and
`KHRONOS_APIENTRY` defined before `<EGL/egl.h>` (see gotcha G-045); template desktop
raylib needs `RAYLIB_DIR` (never the device pkg-config), device templates find `libplayos`
via `PLAYOS_PLATFORM_API_DIR` and multi-profile docs need Wayland-only/no-X11 checks; missing
`glslangValidator` fails the Vulkan template configure with an install hint.

**Evidence** — record the `export-sdk.sh` inventory, `smoke.sh` final line, `file`/`readelf -d`
NEEDED lines for raw samples, emulator runner verdict, and for device checks the Ally
`game-<id>-stderr.log` WINDOW line. See `playos-spec/src/sprints/Sprint-57.md` § Result.
