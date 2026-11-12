# 02 — Build the compositor on this host

> **trigger** work on `playos-compositor`, or `wlroots >= 0.20` configure errors ·
> **last-verified** 2026-09-27 (`/opt/playos-deps` present on this machine) · **danger** none

**Preconditions** — Ubuntu 24.04 ships wlroots 0.17; PlayOS needs **0.20**. The host stack is
built once into `/opt/playos-deps` by `playos-refdistro/scripts/build-host-deps.sh`
(wlroots 0.20.2, wayland 1.24.0, wayland-protocols 1.47, libdrm 2.4.134, libxkbcommon 1.9.2,
pixman 0.46.4, seatd 0.9.1). Build deps: meson, ninja, cmake, `libudev-dev`, `libpixman-1-dev`,
`libseat-dev`, `libxkbcommon-dev`, `libgl-dev`/Mesa, `libgles2`, `hwdata`.

**Steps**

```sh
# once per host (slow; ~10 min)
cd /home/nikmes/playos/playos-refdistro
scripts/build-host-deps.sh

# every build
source /opt/playos-deps/env.sh
cd /home/nikmes/playos/playos-compositor
cmake -B build && cmake --build build -j"$(nproc)"
```

If `source env.sh` is not available, set it explicitly:

```sh
export PKG_CONFIG_PATH=/opt/playos-deps/lib/x86_64-linux-gnu/pkgconfig:/opt/playos-deps/share/pkgconfig
export LD_LIBRARY_PATH=/opt/playos-deps/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}
```

**Success signal** — configure prints a wlroots version `0.20.x`, and
`ctest --test-dir build` reports `gpu-select` passing.

**Known failures**

- `Package 'wlroots-0.20' not found` → `PKG_CONFIG_PATH` missing the `/opt/playos-deps` dirs,
  or `build-host-deps.sh` never ran. Confirm with
  `find / -name 'wlroots*.pc' 2>/dev/null`.
- `libwlroots.so.13: cannot open shared object` at test time → `LD_LIBRARY_PATH` above.
- Do **not** install distro wlroots "to fix" the error: 0.17 removes APIs this compositor uses.

**Evidence** — record the wlroots version in the commit message when you change compositor
code (`wlroots 0.20.2`).

**Backends**: `PLAYOS_BACKEND=headless` (no output, CI-safe), `wayland` (nested inside an existing
session — this is what "nested" means), `drm` (device only). `nested` is **not** a recognised
value: `main.c:14-18` maps only `wayland`/`drm`, so anything else silently becomes headless.
