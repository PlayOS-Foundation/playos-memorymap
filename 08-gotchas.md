# 08 — Gotchas & Lessons Learned

> **scope** accumulated traps and lessons, one entry per symptom ·
> **last-verified** 2026-12-27 · **source of truth** observed behaviour on QEMU/Ally ·
> **cost** ~13k tokens — index only

Do not read top to bottom: scan the index, find your symptom, jump to the `G-###` entry.

## Index

| ID | Symptom you can grep for | Keywords | Destination |
|---|---|---|---|
| G-001 | "blue screen" after a shell abort; NULL listener slot | wl_shm byte order `B,G,R`; "shell role already taken"; append-only logs; "Suspended" still reads input; USB boots installed system | G-001 |
| G-002 | recovery / no-GPU boot → blue screen; compositor crash-loop | `playos.renderer=pixman`, `playos.noshell=1`; GL client can't run on pixman; SimplEDRM; headless backend needs renderer; cmdline read before `/proc`; "rendering and recovery" | G-002 |
| G-003 | crash log stops before the crash; compositor "stopped after DRM modeset" | child stderr block-buffered; LD_PRELOAD fault-logger; `rip=0x0` NULL fn pointer | G-003 |
| G-004 | boot from USB boots the installed system; live USB not live | `EFI/playos/live-usb` marker; `BootCurrent` unusable; efivarfs not auto-mounted; live boot reads installed boot.json | G-004 |
| G-005 | device never idles; analog sticks never quiet | raw evdev is not an activity signal; skipping a frame skips raylib pacing | G-005 |
| G-006 | code change has no effect on device; stale binary in image | `<pkg>-rebuild`; linux-firmware needs `-rebuild` not `-reinstall`; new Kconfig pulls OpenSSL | G-006 |
| G-007 | installer can't release /EFI; mkfs.fat "failed" | `nvme0n1p1` vs `nvme0n1`; mkfs refuses mounted device; keep tools' stderr | G-007 |
| G-008 | installer handoff stalls 2 s then aborts; "shell role already taken" | ack before teardown; role freed on socket close; do not tear session down to install | G-008 |
| G-009 | installer screen drawn over Settings; previous frame visible | render_begin_frame; layout conventions in playos-shell-spec | G-009 |
| G-010 | reserved button hold never fires; no hold gesture | momentary pulse (KEY_F16 / KEY_PROG1); log lines come from query not event | G-010 |
| G-011 | USB stack gone after Kconfig edit; ESP not found at first scan | silent dependency drop; `/data` mounts wrong partition; squashfs read-only; `/tmp` must be tmpfs | G-011 |
| G-012 | black screen after launch | wlroots 0.20 from /opt/playos-deps; wayland-protocols >= 1.47; compositor-ready | G-012 |
| G-013 | no audio in game; silent game | ALSA card 0 HDMI vs card 1 speakers; one PCM owner; `pcmC1D0p`; ADR-0007 | G-013 |
| G-014 | game exec fails; sandbox denies launch | Sprint 12; no_new_privs → Landlock → setuid → seccomp → exec; /etc/group overlay; dynamic games need /lib | G-014 |
| G-015 | edit has no effect / wrong repo edited | refdistro src symlinks; local packages rsync once; versions.lock pins; control.sock perms | G-015 |
| G-016 | test_security hangs or aborts; compositor ctest "has no tests" | exit codes not assert(); mdbook broken link fails | G-016 |
| G-017 | QEMU/host passing is not done | hardware validation gate; MVP smoke test; Sprint 14 | G-017 |
| G-018 | installer worker never starts; mount EINVAL | S14.5; name lookup ambiguous; device paths not normalised; mountpoints are preconditions | G-018 |
| G-019 | autostarted game never shown; "unclaimed surface" | S15-T7; compositor running ≠ session ready; empty logs in killed QEMU; two GPUs; no evdev | G-019 |
| G-020 | Wi-Fi "scan failed" though the request succeeded | `playos_trusted_*` returns 0 = success, -1 = error; standalone probe | G-020 |
| G-021 | redaction leaks first letter of every SSID | assert on pixels, not by eye; measure text start | G-021 |
| G-022 | layout bugs invisible in code — screenshot the UI | type size, signal bars, passphrase mask, hint line | G-022 |
| G-023 | touchscreen driver=NONE; menuconfig "enabled" but driver off | minimal full config hides Kconfig defaults; read the driver symbol, not the menuconfig | G-023 |
| G-024 | no input in game; compositor gets zero input devices | `WLR_BACKENDS=drm` replaces auto-detection → no libinput; emulator receives nothing | G-024 |
| G-025 | wlr_scene hit-test finds nothing; toplevels=0 while rendering | clients are not Wayland surfaces; input via evdev, not wl_touch | G-025 |
| G-026 | deploy silently didn't happen; old binary still running | pkill -f matches own cmdline; background process dies with the call; compare hashes | G-026 |
| G-027 | black screen, hung session after a game fails to start | game-foreground with no surface; killing the game does not recover; reboot recovery | G-027 |
| G-028 | overlay button stops working after restarting the compositor | reboot, don't restart the compositor; overlay never re-registers | G-028 |
| G-029 | `reboot` reports success and does nothing | busybox reboot returns immediately; `reboot -f` works | G-029 |
| G-030 | raylib change has no effect; game runs but never sees input | `/usr/lib/libraylib.so` from playos-raylib, not the shell; `playos-raylib-rebuild` | G-030 |
| G-031 | freshly installed device unreachable over Ethernet | dhcpcd `-Z en* -Z eth*` blocked the wired lease; metric 2000 | G-031 |
| G-032 | LVGL build fails; red/blue come out swapped | env_support must stay; lv_conf.h location; LV_USE_DRAW_SW_ASM; RGB888 is BGR | G-032 |
| G-033 | button presses dropped at random; focus does not move | edge vs level; use shell_input_button_held for periodic reads | G-033 |
| G-034 | undefined references / syntax errors from a truncated commit | 87%-smaller file; check-large-deletions.sh; detached HEAD via symlink | G-034 |
| G-035 | OSK text entry does nothing, no error | S17 OSK; weak symbol resolved to NULL; C_VISIBILITY_PRESET hidden; wayland-scanner `since` ordering | G-035 |
| G-036 | any client can claim the shell/overlay role; only "role already taken" is checked | `playos_manager_v1` bind, `SO_PEERCRED`, socket `0666`, uid 1001 | G-036 |
| G-037 | QEMU framebuffer is black although the shell booted | default stdvga Virtual-1; `Atomic commit failed: Out of memory`; `present zero-copy=0`; use virtio-gpu | G-037 |
| G-038 | devd accepts TCP but never answers when init-spawned | empty client slot fd 0 = `/dev/console`; initialize fds to -1; retry TCP after lo | G-038 |
| G-039 | clock shows a wrong year | date, RTC, NTP | G-039 |
| G-040 | fresh install offers its own version | boot.json 0.1.0, build-info | G-040 |
| G-041 | update "internal error", running slot corrupted | /EFI mountpoint, boot.json, active slot | G-041 |
| G-042 | desktop GLSL 330 shader falls back to default on PlayOS | shader, translation, SHADER log | G-042 |
| G-043 | QEMU emulator: bad playos_overlay_v1 version | stale packages, protocol | G-043 |
| G-044 | EGL/Vulkan works as root, fails sandboxed | glvnd, Vulkan ICD, Landlock | G-044 |
| G-045 | raylib GL43 segfaults at IP 0 right after EGL init; `KHRONOS_APIENTRY` errors | GLAD, khrplatform, load order, libraylib-gl43, `eglGetProcAddress`, no libGL/GLESv2 | G-045 |
| G-046 | Buildroot bump: missing `flit_core`, `objcopy` "file format not recognized", QEMU panic `write error` in `do_populate_rootfs`, stale Mesa libs | host-python 3.15 stamps, binutils 2.46 `--output-target`, embedded initramfs vs `-initrd`, OpenSSL 3.5.10, S84 Wi-Fi reconnect | G-046 |
| G-047 | SDL3 built without desktop GL / virtual joystick; `unknown push op` on update; SSH `reboot` does nothing | `SDL_HIDAPI` gates `SDL_VIRTUAL_JOYSTICK`; assert `SDL_build_config.h`; stale same-name bundle in `/data/updates`; use devd `reboot` | G-047 |
| G-048 | SDK Meson build fails with `-I.../sysroot/.../sdk/...`; `pkg-config` can't find framework pcs; export fails on `/usr` paths | Meson cross file must not set `sys_root` (PKG_CONFIG_SYSROOT_DIR); cross-file template resolved per build; normalize literal `/usr`, `-L/usr/lib`, `-I/usr/include`; `libunibreak:` line | G-048 |
| G-049 | SDL3 game: `Failed to create XKB context`; `SDL_Gamepad` never updates; no joystick events; window drops to shell; `MODE` inject becomes R3; emulator shell `eglGetDisplay failed` | bridge creates `$XDG_CONFIG_HOME/xkb`; `SDL_INIT_GAMEPAD`; `SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1`; don't mix 3.3 GL attrs with `SDL_CreateRenderer`; Mesa GLVND needs `mesa3d-dirclean`; devd uinput DB index shift (TL2/TR2) | G-049 |
| G-050 | SDL3 fullscreen window stays 800x600 windowed on PlayOS; Taisei SDK build resolves sysroot `libSDL3.a`, LTO/mimalloc fails, `cglm/types.h` double sysroot | PlayOS compositor no xdg fullscreen state; `SDL_WINDOW_RESIZABLE`; `default_library=shared`; SDK `bfd-plugins` LTO plugin; `allocator=libc`; host `pkg-config`; `.VERSION` | G-050 |
| G-051 | SDL3 port on Ally: START arrives as L3, no controller input with devd pad, `games list` duplicate, `playos-dev perf` shows 1 fps shell scene, overlay toggle needs KEY_PROG1 | clean-layout uinput pad, unbind xpad `1-2:1.0`, `.old` manifest scan, `games[]` perf entry, uinput keyboard helper | G-051 |
| G-052 | PlayOS raylib port: lightmap RT disappears/mirrored, backgrounded game killed, lifecycle in compat cannot save | single-level `BeginTextureMode`, negative-height RT composite, re-apply screen camera after `EndTextureMode`, keep `EndDrawing()` while backgrounded, lifecycle helpers in main.c | G-052 |
| G-053 | PlayOS game runs ~55 fps with `SetTargetFPS(60)`; `FRAME` fps reads low; `STATS` averages down after the overlay | backend frame pacing hook (`platform_playos_set_frame_pacing`), `SetTargetFPS(0)`, wall-clock 60-frame fps log, `STATS` is wall time | G-053 |
| G-054 | Porting a PSP raylib sample to PlayOS: old devd `not_a_dev_device`, `TakeScreenshot` fails, virtual-pad D-pad dead, `CAVE_TEST=0` enables tests | manual ustar staging, `playos-dev shot`, `DPAD_Y/X` axes + xpad unbind, define test macros only when ON | G-054 |
| G-055 | Keycloak 26.8 automation token gets 401/403; scripts fail after admin TOTP; second-tenant API 403 | `kc-admin-api` client scope, `client.use.lightweight.access.token.enabled`, `client_credentials`, `CONFIGURE_TOTP`, admin-cli direct grants | G-055 |
| G-056 | Keycloak container exits "Read-only file system: /opt/keycloak/lib/quarkus/transformed-bytecode.jar"; 26.8 export drift | read-only rootfs exception (Quarkus auto-build), `AuthnContextClassRef`/`kc-admin-api`/org roles/`idp_link`/priority normalization | G-056 |
| G-057 | `store.playos.dev` deploy: marketplaced can't write/read key; `nofail` volume writes to root; compose fails missing env; `playos store verify --key <b64>` fails | non-root 65532 `/srv/marketplace` + store-key 600, mount guard, `PLAYOS_MARKETPLACE_DB_PASSWORD` in compose/CI/test-local, `--key` wants a file path | G-057 |
| G-058 | VPS `git pull` done but Caddy still serves old routes / store portal 404; `caddy reload` says "config is unchanged" | single-file bind mount pins inode; `docker compose restart caddy` after pull | G-058 |
| G-059 | Game has network but cloud calls stay `offline:true`; `getaddrinfo` fails `EAI_AGAIN` in the sandbox | `/etc/resolv.conf` symlink to `/run/resolv.conf`; Landlock rule on symlink target; `playos-init` `f20d296` | G-059 |
| G-060 | `achievementd import-def` fails `requires points and target`; leaderboard/achievement calls stay `offline:true` (404 `unknown_title`) | definitions not provisioned from the catalog; `import-def` compose-run usage; achievement defaults (S136) | G-060 |

## G-001 — Wayland NULL listener slot aborts the process (blue screen)

- **A NULL listener slot aborts.** libwayland-client prints
  `listener function for opcode N of <interface> is NULL` then `abort()`. We
  bound `zwlr_screencopy_manager_v1` v3 but filled only v1 events; the
  `linux_dmabuf` offer (opcode 5) hit NULL → SIGABRT → shell dead → empty scene.
  **Fill every generated listener member and bind the version you implement**
  (screencopy now v1: wl_shm guaranteed; v3 needs `buffer_done`).
- **Honour the `wl_shm` format.** `XRGB8888`/`ARGB8888` little-endian is
  `B,G,R,X`; `XBGR8888`/`ABGR8888` is `R,G,B,X`. Assuming `B,G,R,X` swapped
  red/blue on hardware (navy `(20,41,76)` drawn `(76,40,20)`). Verify by
  sampling a PNG pixel, not by eye.
- **Roles must be released on disconnect.** `shell_client` stayed set after
  death → restart rejected `shell role already taken` and ran untrusted. Fixed
  with `wl_client_add_destroy_listener` (`3862e4d`); add a destroy handler for
  every trusted role.
- **Append-only logs hide boots.** Find crashes via `grep -n "entering main loop"`
  in `/data/log/shell-stderr.log` and `shell PID N exited: code=-1 signal=6`
  in `init.log` (signal 6 = SIGABRT).
- **"Suspended" stops drawing, not logic.** `_update()` ran under a foreground
  game, so B ("back") called `playos_trusted_terminate_game()` and killed the
  game (`shell 639b73d`). Gate input loops on `!is_suspended`; only
  reserved-button gestures and volume keys act mid-game. When a game dies, read
  *how*: `signal=15` = someone terminated it (`TerminateGame from fd=N`; fd 10
  = shell); `code=0` = self-exit.
## G-002 — Recovery / no-GPU path → blue screen and crash loop

- **Read `/proc/cmdline` only after `playos_mount_virtual()`.** `playos.recovery` was checked before `/proc` existed and silently returned 0 every boot; the button-hold entry used evdev and hid it. Init now logs the cmdline at boot.
- **A headless backend still needs renderer + allocator.** `wlr_output_init_render()` aborts if either is NULL, so a backend-only "fallback" crash-loops the compositor.
- **Create the wlroots backend once.** `wlr_renderer_init_wl_display()` publishes `wl_shm`/linux-dmabuf; retrying a failed backend with a fresh renderer duplicates globals and aborts. Probe outputs with `playos_output_select_from_fd()` then create once.
- **`CONFIG_DRM_SIMPLEDRM` alone creates no card** — `CONFIG_SYSFB_SIMPLEFB` (+ `CONFIG_FB`) registers its device. Both on for ally/qemu; SimplEDRM is last resort.
- **wlroots pixman renderer** (built into `libwlroots-0.20`): `WLR_RENDERER=pixman` + DRM backend drives dumb buffers, so software rendering reaches a display; recovery uses `PLAYOS_RENDERER=pixman`.
- **Testing "no GPU driver":** QEMU `-vga cirrus` (no cirrus DRM here) leaves SimplEDRM; read screen via monitor `screendump` (`scripts/qemu-recovery-check.sh`). Guest logs from `output/qemu/images/data.img` via `mount -o ro,noload`.
- **A GL client cannot run on pixman.** Forcing it starts compositor but Raylib EGL fails (`eglInitialize 0x3001`, no dmabuf/GL), shell crash-loops and init leaves a blue screen. Recovery needs an accelerated renderer or a GL-free `wl_shm` UI; the image has no `/usr/lib/dri` software rasteriser.
- **Broken-graphics hooks:** `playos.renderer=pixman` and `playos.noshell=1` cmdline options honoured by init, used by `scripts/qemu-recovery-check.sh` (F3_APPEND).

## G-003 — Crash invisible: child stderr block-buffered loses the last lines

- **A crash can be invisible because the child's stderr is block-buffered.**
  `child_log_redirect()` points stderr at a file, so stdio buffers it and a
  SIGSEGV takes the last lines with it — the compositor's log looked like it
  "stopped after the DRM modeset". Now line-buffered in init; keep it that way.
- **Fault-logger technique (no reflash needed):** the compositor defaults to a
  headless backend, so you can reproduce and instrument on the running device:
  cross-compile a tiny `LD_PRELOAD` .so that caches the main-object load base at
  constructor time, installs a `SA_SIGINFO` handler and writes
  `sig/fault/rip/rsp/rbp/caller` with raw `write(2)` (no `dladdr` *inside* the
  handler — loader calls there can fault or deadlock, which silently loses the
  report). Run `PLAYOS_BACKEND=headless XDG_RUNTIME_DIR=/tmp/diag
  LD_PRELOAD=... playos-compositor`, drive it with the real shell/overlay, then
  map `caller - lib_base + file_off` from `/proc/<pid>/maps` through
  `addr2line -f -e <lib>` on the build host.
- **`rip=0x0, fault=0x0` means a call through a NULL function pointer** — in
  Wayland code that is almost always a `wl_listener` whose `notify` was never
  set, or an init function that was never called. Check both.

## G-004 — Boot from USB silently boots the installed system

- **The live USB image is live-only, by an explicit switch.** A stick's ESP
  carries `EFI/playos/live-usb` (the medium marker) and `EFI/playos/live-boot`
  (the switch); init refuses to pivot when it sees the switch on the same ESP
  that carries the marker, and stays in the initramfs — which *is* the live
  system. Both files are stamped by `scripts/gen-*-usb-image.sh`, and the
  installer copies only `BOOTX64.EFI` to the target ESP, so an installed system
  never inherits the switch.
- **The live medium is identified under the pivot by its own ESP**: removable
  disks are scanned for an ESP carrying `EFI/playos/live-usb`
  (`playos_removable_esp_has_live_marker()`); when one is present init stays in
  the initramfs. That check needs a **bounded wait** — the stick enumerates at
  ~4.1 s while the pivot decision runs at ~2.1 s (measured), and the boot-time
  shortening of the ESP stage is what removed the accidental 5.5 s cover that had
  made live boots work. Gated on `playos_booted_from_usb() != 0`, so an installed
  boot (a registered, non-USB boot entry) does not wait.
- **The `removable` sysfs flag IS usable**: a SanDisk stick reports `removable=1`
  both directly and behind a dock/hub. An earlier note here claimed the dock
  reported 0 — that was wrong, inferred from a `by-label` symlink that alternates
  between the stick and an installed disk which share filesystem labels.
- **`BootCurrent` is not usable on this firmware**: the Ally reports
  `BootCurrent = 0x0006` while only `Boot0000-0002` exist (the stick is
  `Boot0002`), because it boots removable media through its fallback path and
  never persists the transient entry. `playos_booted_from_usb()` therefore
  cannot be the primary signal for the boot medium.
- **A live boot still reads the installed disk's boot.json** while `/EFI` is the
  name-found (internal) ESP, so its boot accounting can advance the installed
  slot's `boot_count`. Gate that accounting on the same live-medium check.
- **efivarfs is not auto-mounted** (no systemd), and `playos_booted_from_usb()`
  needs it; init mounts it best-effort in `playos_mount_virtual()`.

## G-005 — Device never idles: analog stick drift reads as activity

- **Analog axes are never quiet.** The Ally's right stick rests with a +/-128
  oscillation on `ABS_RY` (measured: 511 <-> 767, ~65 events/s with nobody
  touching it). Any idle/activity heuristic built on *raw evdev traffic* will
  therefore think the user is constantly active. Count **discrete** input
  (EV_KEY, d-pad hat) as activity; if analog must count, use a delta threshold
  well above the drift (the observed step is 256 counts).
- **Skipping a frame also skips raylib's frame pacing.** raylib waits for the
  target FPS inside `EndDrawing()`, so an idle loop that skips drawing spins and
  burns a core unless it sleeps itself (the shell sleeps 4 ms, which keeps input
  latency in single-digit ms). Related: a screen whose *purpose* is watching
  analog values (the Live Input Test) must ask for full frame rate explicitly.

## G-006 — Code change has no effect on the image (stale Buildroot package)

- **Buildroot does not reliably rebuild a `local`-site package when its source
  changes.** Editing `src/playos-recovery/main.c` and running `make ally-dev-usb-image`
  produced an image with the *previous* binary: the bundle shipped and the device
  showed the old behaviour until `playos-recovery-rebuild` was run explicitly.
  After touching a local package's source, always run
  `<pkg>-rebuild` for **each** O= output you care about, then verify the binary
  inside the produced image (`mount -o loop,ro images/rootfs.squashfs` + hash
  against `target/`) *before* bundling or flashing.
- **Adding a `linux-firmware` option needs `-rebuild`, not `-reinstall`.**
  `linux-firmware` selects files at **build** time and bakes them into
  `br-firmware.tar`; the install step only extracts that tarball. So enabling
  e.g. `BR2_PACKAGE_LINUX_FIRMWARE_MEDIATEK_MT7922` and re-running the image
  build silently produced an image **without** the Wi-Fi firmware, and
  `linux-firmware-reinstall` re-extracted the stale tarball and changed nothing.
  `make linux-firmware-rebuild` (or `-dirclean`) regenerates the tarball; verify
  with `find output/<target>/target/lib/firmware -iname '*MT7922*'` before
  flashing. Same class of trap applies to any package whose install list is
  computed from its Kconfig options.
- **A new package option may pull a large dependency you did not plan for.**
  `BR2_PACKAGE_WPA_SUPPLICANT_WPA3=y` selects **OpenSSL**, which added ~10 min
  and ~3 MB to the image. Expected (SAE needs a real crypto backend), but it is
  worth knowing before wondering why the build suddenly compiles OpenSSL.

## G-007 — Installer can't release /EFI — parsing a partition name wrong

- **Never parse a partition out of a device name — ask sysfs.**
  `nvme0n1` *is* a disk that ends in a digit, so "strip the trailing number"
  turns it into `nvme0` while `nvme0n1p1` becomes `nvme0n1`: the two never match.
  That silently stopped the installer handoff from releasing `/EFI` (it decided
  the ESP was "not on the install target"). Use
  `/sys/class/block/<dev>/partition` (exists only for partitions) plus the
  resolved parent directory — verified on the Ally: `nvme0n1p1 -> nvme0n1`,
  `sda1 -> sda`, `nvme0n1 -> nvme0n1`.
- **mkfs refuses a mounted device** with exit 1 and
  `<dev> contains a mounted filesystem`; the kernel also cannot re-read a
  partition table that is in use. So release every mount on the target before
  repartitioning — and do not rely on someone else having done it:
  the installer calls `playos_format_release_target()` before step 0.
- **Keep the tools' stderr.** `run_cmd()` used to send it to `/dev/null`, so a
  failure reduced to "mkfs.fat failed (exit 1)" and cost hours of guessing. It
  now captures (and drains) the child's output into the error string, which the
  installer logs and shows on screen.

## G-008 — Installer handoff stalls: shell role already taken

- **Ack a synchronous IPC request before you start tearing the caller down.**
  `playos_trusted_start_installer_target()` is a `send_and_recv()`, so the shell
  blocks in `recv()` for `StartInstallerAck`. init used to send that ack *after*
  the handoff, and the handoff waits for the shell to exit — the pair stalled for
  the whole 2 s timeout, and by the time the old shell's Wayland client finally
  disconnected the installer had registered, been rejected with
  `shell role already taken` and aborted (`eglInitialize failed`). The ack now
  means "accepted, handing over now" and goes out first. Same rule for any future
  trusted call whose handler stops the caller.
- **The compositor only frees a trusted role when the client's socket closes**, so
  a handoff that replaces a client must ensure the old process is *gone* before
  spawning its replacement: SIGTERM then SIGKILL after 800 ms
  (`stop_client_hard()`), plus a short settle. The overlay is the first client
  the handoff kills and the shell handles SIGTERM (so it can outlive the wait),
  which is how this bit. The compositor now logs the holder pid on a rejected
  claim and every role release — read those lines first when a handoff misbehaves.


- **Do not tear the session down to install.** The S13.7 handoff stopped the
  compositor only so `/data` could be unmounted; that cost a DRM modeset blink
  (a black flash) and silently discarded the installer's log. Now only the UI
  clients make way, the compositor keeps running (the installer claims the shell
  role, freed when the shell dies) and `/data` stays mounted; `/EFI` is released
  only when it is on the install target. A failed install hands the session back
  to the shell instead of rebooting.
- The installer must **look like the shell** (same Silkscreen font, navy
  palette, 15% column) — otherwise the handoff reads as a different app.

## G-009 — Installer screen drawn on top of Settings (frame not cleared)

- **Every screen must clear the frame first** (`render_begin_frame()`), because
  the renderer keeps the previous frame's pixels. A screen that forgets is drawn
  *on top of* the previous screen — the installer screen appeared over Settings
  with both fully legible on hardware. The installer and recovery screens were
  the two offenders.
- Screen layout conventions live in `playos-spec/src/playos-shell-spec.md`
  ("Layout Conventions"): content column `0.15 * width`, row rhythm
  `8 * label_scale`, right-aligned affordance on selectable rows, hint line at
  `height - scale * 45` (above the status bar), and the three-zone status bar
  (battery / temperatures / profile + thermal). Reach for those instead of
  inventing per-screen spacing; the settings screen had drifted (16*scale info
  rows, a tab strip inset from the column, a half-empty selection bar).

## G-010 — Reserved buttons never fire a hold (momentary pulse, no gesture)

- **The Ally's reserved buttons are momentary pulses — no hold gestures.** A raw
  evdev trace (2026-09-12) shows the Command Center button emitting `KEY_F16`
  press **and** release within the same shell poll (~1 ms apart), and Armoury
  Crate emitting `KEY_PROG1` the same way. Physically holding either button
  changes nothing, so `shell_input_button_held()` can never observe them — a
  "hold COMMAND" gesture is impossible on this hardware. Use the edge query
  `shell_input_button_pressed()`, which explicitly catches a press+release that
  lands inside one poll. Contrast: the volume keys on the vendor node
  (`KEY_VOLUMEUP/DOWN`) *do* report sustained presses (288–321 ms measured), so
  the shell can see holds when a device produces them.
- **"button 0x… pressed" log lines come from the query, not the event.** They
  are emitted inside `shell_input_button_pressed()`, so a button that no screen
  queries logs nothing. Absence of a line does not prove the button never fired.
  Log explicitly in the action handler instead (the screenshot path now logs
  `screenshot requested (ARMOURY CRATE|COMMAND)`).
- Reserved vendor keys are opened by the shell as *roles* (`asus`, `vendor`,
  `power`); the raw-debug lines print the role, not the device name.

## G-011 — USB stack gone after a kernel config edit (deps dropped silently)

- **Kernel config drops dependencies silently.** The Ally kernel once lost its
  entire USB stack because a Kconfig edit dropped deps (fixed `9aed2a4`). When
  editing `linux.config`, re-check the generated `.config` and test USB/NIC in QEMU.
- **ESP can appear late on NVMe.** `playos-init` retries ESP find+mount for late
  partition registration (`f82a887`). Don't assume the ESP exists at first scan.
- **`/data` can mount the wrong partition.** Prefer the removable USB stick over
  the internal NVMe `playos-data` during install/first boot (`974e3ca`,
  `e81aaae`).
- **Rootfs is read-only squashfs.** Persistent state goes under `/data` ONLY.
  Runtime `mkdir` under `/` fails; create bind-mount targets in the overlay
  (e.g. `/root/.ssh` for Dropbear).
- **`/tmp` must be tmpfs** on the squashfs root (`9fb5a49`), or tools that
  mktemp in `/tmp` fail.

## G-012 — Black screen after launch (render loop + configure ordering)

- Compositor builds need wlroots 0.20 from `/opt/playos-deps`:
  `PKG_CONFIG_PATH=/opt/playos-deps/lib/x86_64-linux-gnu/pkgconfig:/opt/playos-deps/share/pkgconfig`.
- wlroots pc files pull `wayland-protocols >= 1.47` — include
  `/opt/playos-deps/share/pkgconfig` in the path or configure fails.
- Black-screen root causes were render loop + initial configure ordering
  (`99309817`). The compositor readiness file is `/run/playos/compositor-ready`.

## G-013 — Game has no audio (PCM held by shell / wrong ALSA card)

- **ALSA card routing:** Ally card 0 is the GPU's HDMI audio; the internal
  speakers are card 1 (ALC294 → CS35L41). `etc/asound.conf` sets
  `defaults.pcm.card 1` / `defaults.ctl.card 1`. Games need `/dev/snd` in the
  Landlock allowlist and `playos-game` in the `audio` group or audio breaks.
- Shell retries audio init until card 1 registers late (`31bc6ed`).
- **One PCM owner at a time — check who holds `pcmC1D0p` before debugging game
  audio.** The shell opens the default playback PCM for its UI tones; if it keeps
  it while a game runs, the game's `InitAudioDevice()` fails with
  `ALSA lib pcm_dmix.c:1000:(snd_pcm_dmix_open) [error.pcm] unable to open slave`
  → `WARNING: AUDIO: Failed to initialize playback device` → silent game (Invaders
  logs `[audio] no audio device — running silent`). It looked **intermittent**
  (an earlier boot where the shell's own audio init had failed left the PCM free
  and the game played fine), which is what makes it worth stating plainly: the
  game logging nothing is a *symptom*. Read
  `grep -E '^(state|owner_pid)' /proc/asound/card1/pcm0p/sub0/status` and
  `ls -l /proc/<pid>/fd | grep snd`.
  **Fixed in `playos-shell` `c055e26`** (ADR-0007): `GAME_STARTED` unloads the
  tones and calls `CloseAudioDevice()`; `GAME_EXITED`/`GAME_CRASHED` let the
  per-frame bootstrap re-init and rebuild them. Verified on the Ally by launching
  via `control.sock`: PCM owner 637 (shell) → 669 (game, `procedural SFX ready`)
  → 637 (shell, `audio device ready`). Volume keys still work in-game because
  they use the *mixer* (`controlC1`), which the game does not hold.

## G-014 — Game exec fails under the sandbox (Landlock/seccomp order)

- **Sandbox order is fixed:** `no_new_privs → Landlock → setuid → seccomp → exec`.
  Landlock's `restrict_self` needs `no_new_privs`; seccomp denies `setuid`, so
  the credential drop must happen before the filter installs.
- **Landlock `add_rule` on a missing path fails** (`ENOENT`) — per-game
  saves/cache dirs are pre-created (`0700`, chowned 1001) before rules are added.
  An `allowed_access = 0` rule is rejected (`ENOMSG`); default-deny is the
  mechanism, not explicit deny rules.
- **`/etc/group` overlay replaces the generated file.** Adding a group
  membership means editing `board/common/rootfs-overlay/etc/group`, not just
  the users table.
- **seccomp install can be blocked by an outer sandbox.** On this dev host
  `prctl(PR_SET_SECCOMP)` returns `EACCES`, so `test_security` skips that check
  (exit 30). The filter must be validated in QEMU/on-device.
- **Games are dynamically linked** (musl + shared libraylib/libplayos) — the
  Landlock allowlist must include `/lib` and `/usr/lib` (read+execute) or every
  game exec fails on the interpreter. This is why a full seccomp *allowlist*
  was deferred in favor of a deny-list.
- **Ed25519 verify uses point `pack`, not raw field `pack25519`** for the R
  comparison — mixing them up silently fails verification.

## G-015 — Edit the component repo, not the refdistro symlink

- **The component repos are symlinked, not copied.** `playos-refdistro/src/playos-*`
  are symlinks to the sibling repos (`../../playos-init`, etc.), so
  `src/playos-init/ipc/ipc.h` IS `playos-init/ipc/ipc.h` — there is only one
  file. Edit and commit in the component repo; refdistro shows nothing for it
  (`src/playos-*` is gitignored). Exceptions that are real in-repo dirs:
  `src/playos-installer`, `src/playos-overlay`, `src/playos-raylib`.
- **Local packages are only rsync'd on first Buildroot configure.** The
  Makefile `dirclean`s all `playos-*` packages before each build so `src/`
  edits are picked up. Don't bypass that.
- **`versions.lock` pins are consumed by the build.** After merging a component
  change that the image should use, bump the pin
  (edit `versions.lock` directly — no helper script yet).
- Control socket is `0660 root:1000`; peer check accepts gid 1000 **or uid 0**.
  The shell/overlay currently pass via uid 0 (they still run as root).

## G-016 — test_security reports via exit codes, not assert()

- `test_security` runs Landlock/seccomp in forked children and reports via exit
  codes — don't call `assert()` in those children.
- Host `ctest` for the compositor currently has **no tests**; it only proves
  compilation.
- Spec repo builds with `mdbook build`; a broken link or table fails it.

## G-017 — QEMU/host passing is not done (hardware validation gate)

QEMU/host passing ≠ done. Sprints 11.5–13.7 are on-device validated on the ROG
Ally and ZenBook. The remaining hardware gate is Sprint 14: the 19-criterion
MVP smoke test, the performance baseline, and SimpleDRM/low-graphics recovery
validation. See [`09-next-steps.md`](09-next-steps.md).

## G-018 — Installer worker never starts after sharing code (S14.5)

Extracting the install engine into `libplayos-install` so the standalone installer
and the screen-less `playos-install-worker` could share it was right, but the
second front-end exposed four things the first one had always quietly done for it.
Three are the same shape, and none appeared in a build, a code review or a QEMU
run - only on the device:

- **Name-based lookup is ambiguous when both media share partition names.**
  `playos-a` exists on the stick *and* on the internal disk (where it is a raw
  squashfs slot, not the ext2 payload). Init's label lookup found the internal one
  and `mount` failed with `EINVAL`, so the worker never started. The shell already
  found the payload by *contents*, so it now passes that device through the IPC.
- **Device paths are not normalised.** The shell sends `/dev/nvme0n1`; the step
  helpers add `/dev/` themselves, giving `/dev//dev/nvme0n1`. Normalise once, at
  the shared boundary, and check both spellings.
- **Mountpoints are preconditions.** `efi.c` mounts at `/mnt/efi` without creating
  it; only the standalone installer's `main()` did that. The error reads
  `mount /dev/nvme0n1p1: No such file or directory`, which looks like a missing
  *device* but is a missing *directory* - check `ls -ld` on the mountpoint before
  believing a device error.
- **Replacing a call is not replacing its consequences.** The shell's hold branch
  ended with `current_screen = SCREEN_SETTINGS`, correct when the install was a
  handoff to a separate app. The new flow kept drawing its cards - on a screen the
  user was not looking at, so a complete, successful install looked like nothing
  happened. When you replace a mechanism, grep for what the *old* mechanism was
  responsible for, not just the call you removed.

## G-019 — Autostarted game runs but is never shown (unclaimed surface)

- **"The compositor is running" is not "the session can accept a game."**
  Autostart fired as soon as `compositor_state == COMPOSITOR_RUNNING`, but the
  compositor's *control connection* and the shell's `ShellReady` listener register
  a fraction of a second later. `SetExpectedGame` was dropped
  (`no compositor connection; cannot send SetExpectedGame`) and `GameStarted` had
  nowhere to go, so the game ran and rendered raylib into a surface the compositor
  never classified (`playos-compositor: unclaimed surface`) and `fps ... game=0`.
  Gate any programmatic launch on `compositor_conn_fd >= 0 && shell_listener_fd >= 0`.
- **The guest's log files are empty in a killed-QEMU disk image.** QEMU is stopped
  with SIGTERM, so `/data/log/*` inodes still show size 0: the writes (and the
  init.log fd) are in the ext4 journal. Replay it on a *copy* first
  (`cp` + `e2fsck -fy`, then `debugfs -R "cat /log/..."`). `debugfs` also pads
  its output with NULs, which makes `grep` call the file binary — `tr -d '\0'`
  or `grep -a`.
- **Don't give QEMU two GPUs and expect the compositor to pick the good one.**
  With the default VGA plus `-device virtio-gpu-pci`, wlroots selected
  `card1` (bochs-drm) and every atomic commit failed
  (`connector Virtual-2: Atomic commit failed: Out of memory`) while `fps shell=N`
  kept counting composited frames. `-vga none` + virtio-gpu removed the errors.
- **QEMU's kernel had no evdev at all.** `board/qemu-x86_64/linux.config` had
  `INPUT_KEYBOARD`/`ATKBD` but `# CONFIG_INPUT_EVDEV is not set`, so the guest
  exposed no `/dev/input/event*` and a game could never receive input. Enable
  `INPUT_EVDEV` (and `VIRTIO_INPUT` for `virtio-keyboard` / `-object input-linux`
  pass-through) — the game's input backend then finds the devices and honestly
  reports "no controller" for a keyboard rather than silently reading nothing.
- **The game's own stderr is the best render probe.** raylib logs
  `Platform backend: PLAYOS (Wayland + EGL/GLES2)` and
  `DISPLAY: Device initialized successfully`; if the compositor log then shows
  `game surface added to scene (role 3)` + `game=N`, the device artifact really
  rendered. A blank compositor log with those lines present means a policy/role
  problem, not a graphics problem.

## G-020 — "scan failed" though the request succeeded (0 = success)

`libplayos-trusted` follows `playos_trusted_query_status()`: **0 = success**,
with the reply JSON copied (NUL-terminated) into the caller's buffer; **-1 =
error**. Reading the return value as a byte count silently discards every
successful reply. This cost a full debug cycle on the shell's Wi-Fi scan: the
relay, the bridge and wpa_supplicant were all fine, and the UI still said "scan
failed" because `rc == 0` was tested as `> 0`.

Two habits that stop this class of bug:

- when a request wrapper's contract is not obvious, print it from a **standalone
  probe** that reproduces the caller's exact shape (here: fork + request in the
  child + pipe) before changing application code;
- have the helper report the raw return value into the caller's log, so a
  failure is diagnosable from `shell-stderr.log` rather than only from a message
  on screen.

## G-021 — Screenshot redaction leaks the first letter

Redacting a screenshot for publication, the first pass left the **first letter of
every SSID** visible (the blocks started one character too late). A model asked to
transcribe the image caught it — "M, S, S, S, A, C, C" — which is exactly the kind
of leak that survives a casual glance.

What worked: after blocking, scan the redacted pixels for any remaining white glyph
pixels in the redacted regions and fail loudly. Measuring the text's true start
(first genuinely white pixel; signal bars are green and don't confuse it) beats
guessing an offset. Proof the right file shipped: the served image was 24 KB, not
the 100 KB original.

## G-022 — Screenshot the UI — catches layout bugs reasoning misses

Five layout bugs in the Wi-Fi screen were found by having screenshots read back
rather than by reading code: type smaller than the surrounding chrome, signal bars
drawn on top of SSIDs, two columns anchored to the same edge, the passphrase mask
overwriting its own label, and a hint line clipped mid-glyph past the scissor. Each
had a plausible-looking line of code behind it. If a display is available, look at
the thing.

## G-023 — Touchscreen driver=NONE while the menuconfig says enabled

`board/ally/linux.config` is applied as the complete kernel `.config`
(`BR2_LINUX_KERNEL_CUSTOM_CONFIG_FILE`), and it is minimal — anything it does not
mention takes its Kconfig default. That produced a genuinely confusing state on
the Ally: `CONFIG_I2C_HID=y` was present in the built `.config` (the symbol is a
`menuconfig` with `default y`), while the thing that actually binds hardware,
`CONFIG_I2C_HID_ACPI`, was absent — so the I2C-HID menu looked "enabled" while no
touchscreen driver existed and all six ACPI input nodes reported `driver=NONE`.

Lesson: to decide whether a driver is present, read the *driver* symbol (or the
built `vmlinux`), never the menuconfig. The panel was identified by its ACPI
companion id in the i2c client's modalias (`acpi:NVTK0603:PNP0C50:`) — `PNP0C50`
is the HID-over-I2C marker and is what `i2c-hid-acpi`'s match table carries.

## G-024 — No input at all: WLR_BACKENDS=drm drops libinput

`playos-compositor/src/drm_backend.c` set `WLR_BACKENDS=drm` to avoid a nested or
headless backend being picked. But that variable *replaces* wlroots'
auto-detection rather than adding to it, so the libinput backend was never created
and the compositor received **no input devices at all** — on every target, since
forever. pointer, touch and keyboard alike.

How it looked: the Ally had a bound touchscreen (`event5`), running udevd, and
libseat opening a seat fine (`Seat opened with backend 'builtin'`), yet
`/data/log/compositor-stderr.log` showed zero attaches — including zero keyboard
attaches, which is the control that proves the fault is upstream of any device.

It also explains the emulator receiving nothing when virtio-keyboard/mouse/tablet
were attached. An earlier version of this entry blamed a missing session there;
that was wrong, and the `drm,libinput` fix covers both.

Two transferable points: a "should be testable" claim needs evidence like any
other, and wlr_log output does not reach the serial console — the compositor's log
is `/data/log/compositor-stderr.log` in the data image, read with `debugfs` after
replaying the journal on a copy.

## G-025 — Scene shows toplevels=0 while the shell renders

Designing touch input, the assumption was that client surfaces are `wlr_scene` nodes and can be
hit-tested with `wlr_scene_node_at`. Measurement said otherwise on the Ally: the scene held only
a full-screen background rect, `toplevels=0` while the shell was rendering, and
`playos_overlay_v1::set_surface` turned out to be a stub. PlayOS clients do not present as
Wayland surfaces at all — input reaches them through `libplayos` → evdev, and presentation is
zero-copy through the compositor's own path.

Cost: a session spent building seat forwarding that could never fire, plus a sprint re-scope.
Lesson: before designing anything on top of a framework's structure (scene graph, seat,
protocol), prove that structure is populated — a debug print of the root's children and the
tracked-clients list took one build and settled it. Related: `WLR_BACKENDS=drm` had disabled the
libinput backend for every target since the beginning, which is why *no* input device ever
reached the compositor until it was found.

## G-026 — Deploy silently didn't happen (old binary still running)

Verifying touch on the Ally cost four attempts, and every failure was a *deploy* failure that
looked like a code failure. All three are now checks, not hopes:

1. **`pkill -f <pattern>` matches its own command line.** `pkill -f /data/touchprobe` killed the
   ssh session running it, so the `cat > /data/touchprobe` that followed never executed - the
   device kept running the *old* binary while the log looked plausible. Use `kill $(pidof name)`
   or `pkill -x name` (exact match).
2. **A background process launched inside a tool call dies with that call**, `nohup`/`setsid`
   notwithstanding - and over Dropbear its session tree goes with it too. A liveness check
   performed *inside the launching session* is therefore meaningless: it passes, then the
   process dies. Use the harness's background mode, and confirm liveness from an *independent*
   connection afterwards.
3. **Compare hashes after every deploy.** `md5sum` on both sides (or `sha256sum /proc/<pid>/exe`
   for a running process) is the only proof that the bytes you built are the bytes running. Two
   of the four attempts would have been caught instantly by this one line.

## G-027 — Game dies before presenting → black screen, hung session

Measured: a game window that fails on startup left the compositor in game-foreground with no
surface and no crash event to observe, so the shell stayed suppressed and the screen showed the
compositor's background colour. Killing the game process did **not** recover it; restarting the
compositor, and then the shell (which survives a dead connection holding its old pid), brought
the UI back.

**Partial fix (2026-12-28, `playos-init` `e272920`):** when the launched process exits (or
spawn fails), init now sends `ClearExpectedGame` so the compositor returns to
`SHELL_FOREGROUND`; this also restores the shell's OSK/text requests, which were refused with
`playos_text: request refused (pid N is not the foreground client)` while stuck in
`GAME_STARTING`. A state-machine timeout for a process that stays alive without presenting a
surface remains future work. On older images, this is the recovery procedure.

**Why the game died is not established.** The first hypothesis - statically linked games vs a
dynamically linked test build - was tested and rejected: the shipped sample is dynamically
linked too (`file` on the installed binary), and the samples package links `-lraylib -lplayos`
without `-static`. Next step is `init.log` plus the game's own log on the device, which record
the spawn and whatever the launcher made of it.

The lesson that did hold: verify a claim before writing it down. This entry was first committed
asserting the static/dynamic cause, which the very next command disproved.

## G-028 — After restarting the compositor the overlay button stops working — reboot

Restarting the compositor (and then the shell, which survives a dead connection holding its old
pid) does bring the shell back from a stuck game-foreground state - but it leaves the trusted
session broken: the overlay process never re-registers, so the Armoury button stops raising the
menu and its press reaches the game instead. The designed ordering (init -> compositor -> shell
-> overlay) only happens at boot. **Reboot instead**; it takes about a minute.

## G-029 — Plain `reboot` reports success and does nothing (use -f)

`/sbin/reboot` (busybox) returns immediately and leaves the uptime unchanged - the shutdown
handshake appears to hang. **`reboot -f` works.** Two attempts with plain `reboot` were made
before this was noticed, and both *looked* successful (the command returned cleanly, the device
stayed reachable), which is exactly the failure mode this file exists to catch: a command that
reports success and changes nothing.

## G-030 — Raylib change has no effect: game runs but never sees input

Changing `playos-shell/external/raylib` and rebuilding `playos-shell` updates the *shell's*
private build only. The library that games and the shell load at runtime is installed by the
separate `playos-raylib` package, so a raylib change reaches the device only after
`playos-raylib-rebuild`. Symptom of getting this wrong: a game runs, draws its own background,
and simply never sees input - the mapping it depends on is not in the library it loaded. Found by
reading `readelf -d` on the test binary and the shipped game (identical NEEDED lists, so the
difference was the library's *age*, not its name) and `ls -l` on the installed file.

## G-031 — Freshly installed device unreachable over Ethernet (dhcpcd hardened)

Sprint 16's Wi-Fi work hardened dhcpcd with `-Z en* -Z eth*` plus a single-interface
invocation, commented as "dhcpcd may not touch a wired NIC at all - it is the developer's link to
the device". The intent was to leave the wired link undisturbed; the effect was that the wired
port **never received a lease at all**, so a freshly installed device on a dock was unreachable
over Ethernet. The image's own `/etc/dhcpcd.conf` even documents wired SSH as a supported
workflow, and an earlier "the wired interface is gone" observation was blamed on the dock cable
instead of on this change.

Fixed by letting dhcpcd manage every NIC and giving `eth*`/`en*` `metric 2000` in
`/etc/dhcpcd.conf`, so wired works while Wi-Fi still wins the default route.

The lesson is narrower than "test more": when a change's *comment* states an intent that the
*code* cannot deliver, that gap is the bug. Read the comment against the mechanism, not next to
it. Both this and the `WLR_BACKENDS` line failed the same way - one line whose stated purpose and
actual effect were opposites.

## G-032 — LVGL build fails, or red/blue come out swapped

Found while vendoring LVGL v9.5.0 for the shell spike. All cost a build cycle each:

1. **`env_support/` must stay.** A "strip the docs" tidy-up that also removes `env_support` breaks the
   CMake configure step: LVGL's `CMakeLists.txt` includes files from it. Strip only
   `demos/docs/examples/tests/zephyr`.
2. **`lv_conf.h` belongs at the top-level project directory.** LVGL's `os_desktop.cmake` looks for
   `${CMAKE_SOURCE_DIR}/lv_conf.h` and fails with "Configuration file: ... - not found" otherwise. A
   symlink from the project root to the vendored file satisfies it.
3. **`LV_USE_DRAW_SW_ASM=NONE`, and remove the ARM `.S` files.** The default auto-detected the ARM
   Helium blend on an x86-64 cross build, and LVGL's source *glob* still collected
   `src/draw/sw/blend/helium/*.S` after the config was set. Deleting them is correct for an x86-64
   target, not a workaround.

And the colour one, which no build flag fixes:

4. **LVGL's `RGB888` is stored B,G,R in memory**; raylib's `PIXELFORMAT_UNCOMPRESSED_R8G8B8` is R,G,B.
   Uploading one into the other swaps red and blue - the spike's "RED" block came out blue until the
   `flush_cb` swapped the outer channels. Related trap: uploading 3-byte pixels into a 4-byte RGBA
   texture makes the fourth byte come from the next pixel's red, which for a dark UI is ~0 - a fully
   transparent sprite, i.e. nothing on screen at all rather than anything obviously wrong.

## G-033 — Button presses dropped at random (edge fed to a level reader)

The shell's `shell_input_button_pressed()` is an edge that is true for a single shell frame; LVGL's
keypad device expects a *level* ("pressed while held"). Feeding an edge to a device that reads on a
timer drops presses at random - the operator hears the shell's beep and the focus does not move. Use
the level accessor (`shell_input_button_held`) for anything driven from a periodic read.

### ...and the *closure*, not just the direct list

Checking the shell's own `NEEDED` entries was not enough: `liblvgl.so.9` needs
`liblvgl_thorvg.so.9`, so the staged shell still failed to load - with a message naming the
*library's* dependency, not the binary's. Walk the closure (or just stage everything the
package installed) before mounting anything over a system path.

The package itself was correct throughout: `playos-lvgl` installs both libraries into the
image. What failed was my staging of them, twice, in the same way - which is the actual
lesson: a package's value is in the image, and hand-staging a package's output is exactly
where this kind of mistake lives.

## G-034 — Undefined references / syntax errors from a truncated commit

`playos-init/src/supervisor.c` was committed as a 278-line fragment instead of 2174
lines. The errors that followed pointed everywhere except at the cause: first a syntax
error inside the fragment (a comment containing `en*/`, whose `*/` closed the block early,
plus a function left with unbalanced braces), then undefined references once that was
patched, because the functions themselves were gone.

What found it was comparing line counts across commits:

    git show <older>:path/to/file | wc -l
    git show <newer>:path/to/file | wc -l

Now automated: **`playos-tools/tools/check-large-deletions.sh`** flags any file that loses
more than half its content (and at least 100 lines) in a commit or in the staged set, and
is installed as a `pre-commit` hook in every playos repo. Override a deliberate big
deletion with `PLAYOS_ALLOW_BIG_DELETE=1`.

Two related traps from the same incident, both worth remembering:

- **`src/playos-init` is a symlink to `../../playos-init`**, not a clone, so a
  `git checkout <sha>` under `src/` moves the *real* repository and detaches its HEAD.
  Two commits were made on a detached HEAD that way and were nearly lost.
- **`make ...-dirclean` does not always refresh a local package's copied source.** Removing
  `output/<target>/build/<pkg>-*` is what finally re-extracted it - the build had been
  compiling a stale 285-line copy while the source said 2174.

## G-035 — OSK text entry silently does nothing (hidden symbols)

`libplayos` exposes `playos_input_request_text()`/`poll_text()` and reaches the Wayland transport
through weak references (`playos__platform_text_*`), which the raylib PlayOS backend defines. This
keeps libplayos free of a Wayland dependency (the desktop SDK profile links no PlayOS backend and
must still build), but it has a trap:

- **raylib is built with `C_VISIBILITY_PRESET hidden`.** A plain (non-`RLAPI`) function in
  `rcore_playos.c` is therefore *not* exported from `libraylib.so`, libplayos's weak reference
  resolves to NULL, and text entry silently does nothing — with no error anywhere. The hooks carry
  `__attribute__((visibility("default")))`.
- The reverse direction is what makes it work at all: a shared library may resolve an undefined
  symbol against the executable, and GNU ld auto-exports a symbol the executable defines when a
  linked shared library references it. So the *shell* (static raylib in-tree) works without
  `-rdynamic`; verify with `nm -D` on the executable (the hooks appear) and `nm -D libplayos.so`
  (`w`, weak undefined).

Related, from the same sprint: the OSK transport is the compositor brokering `playos_text_v1` for
*both* games and the shell (the shell is an SDK-built raylib client with its own Wayland connection,
so an `init` relay would have added a second copy of the focus state for no boundary). The seven
`playos-v1.xml` copies are kept byte-identical by
`playos-tools/tools/sync-playos-protocol.sh` (canonical: `playos-runtime/protocols/`) — edit one,
run the script, never copy by hand. And `wayland-scanner` refuses to emit on a `since` that is not
non-decreasing in document order, so v2 messages must be declared *after* all v1 ones.

## G-036 — Any client can claim the shell or overlay role

- **`playos_manager_v1` bind does not check credentials.** `compositor.c:487` states that per-client
  trust "is enforced at the playos_manager_v1 protocol bind (SO_PEERCRED against
  playos-trusted), not at the socket". It is not: `playos_manager_bind()`
  (`playos_manager.c:44`) accepts every client, and `playos_trusted_client_claim()`
  (`trusted_client.c:60`) only rejects a *second* claim and logs the holder's gid.
- The Wayland socket is `chmod 0666` on purpose — games run as uid 1001 and must connect — so
  "whoever claims first wins" is the entire policy for the shell/overlay roles.
- Exposure is narrow but real: a game only runs after the shell already holds the role, but the
  overlay is disconnected most of the time, and after a shell crash there is a ~250 ms window
  before init restarts it.
- Fix direction: call `wl_client_get_credentials()` in `playos_manager_bind()` (the same call
  already exists at `trusted_client.c:85`) and post `PLAYOS_MANAGER_V1_ERROR_*` for uid 1001.
  Then the claim refuses a game instead of merely logging it.
- Until fixed, do not describe the role boundary as enforced (`07-security.md`).

## G-037 — QEMU framebuffer is black although the shell booted

Symptom: the QEMU boot reaches the shell (`ShellReady` is registered, guest logs show the
new scene) but `screendump`/VNC is entirely black.

Cause: the default QEMU stdvga exposes `Virtual-1`. wlroots' DRM atomic commit fails with
`Atomic commit failed: Out of memory`, and the compositor reports `present zero-copy=0`.
The shell is running; the scanout never lands, so the framebuffer stays black.

Fix: boot with virtio-gpu and capture from the QEMU monitor:

```sh
qemu-system-x86_64 ... -vga none -device virtio-gpu-pci \
  -display none -monitor unix:/tmp/playos-monitor.sock,server,nowait
printf 'screendump /tmp/playos.ppm\n' | nc -w 2 -U /tmp/playos-monitor.sock
```

## G-038 — devd accepts connections but never answers (init-spawned)

Symptom: `playos-devd` logs `tcp listener 127.0.0.1:7788 ready`, the port accepts connections,
but no `hello` response arrives; the CLI times out.

Cause: `g_clients[]` was zero-initialized, so every empty slot had `fd = 0`; when init spawned
devd, fd 0 was `/dev/console` and the poll loop blocked reading it. Fix: initialize client
slots to `fd = -1` before the loop (`779c472`, S30 post-close, 2026-12-04).

## G-039 — clock shows a wrong year
`date` shows a past year, the clock is hidden, HTTPS rejects certificates. Cause: the firmware
clock is wrong; the kernel reads a persistent clock, so do not add `RTC_CLASS`. Fix: `Sprint-47`,
[recipe 15](RECIPES/15-system-time.md).

## G-040 — a fresh install offers its own version
After a clean install `boot.json` carries the manufactured `0.1.0`; compare
`/etc/playos/build-info` `PLAYOS_VERSION` (boot.json fallback) and reconcile the slot at boot
(`30e5b68`).

## G-041 — update "internal error" and a corrupted running slot
No `/EFI` in the rootfs → the ESP never remounts after pivot → `update_apply` reads boot.json
uninitialized and writes the active slot. Fix: post-build creates `/EFI`; init mounts the ESP
on demand and refuses without boot.json or onto `/` (`91e9752`).

## G-042 — desktop GLSL 330 falls back to default on PlayOS
Symptom: shader works on desktop but renders unshaded on device; raylib logs
`Failed to load custom shader code, using default shader`.
Cause: PlayOS raylib compiles GLSL ES 3.00; S54 translates only exact `#version 330` /
`#version 330 core` vertex/fragment (`playos_shader_compat.h`, log `translated GLSL 330 ->
GLSL ES 3.00 (PlayOS)`); other versions/desktop-only features fail at the ES compiler.
Check `/data/log/game-<id>-stderr.log`; prefer native `#version 300 es`; see SDK docs.

## G-043 — QEMU emulator: invalid version for playos_overlay_v1
Symptom: emulator shell/overlay exit 1 with `invalid version for global playos_overlay_v1
(8): have 1, wanted 2`, restart loops, no autostart surface.
Cause: stale local package binaries/protocol bindings in `output/emulator` after rebuilding
only one component. Fix: rebuild all local components and rootfs.cpio, or run
`make emulator-build`. See G-006.

## G-044 — EGL/Vulkan works as root but fails sandboxed
`eglInitialize`/Vulkan fail in a game while a root probe passes: libglvnd/Vulkan need `/usr/share/glvnd/egl_vendor.d/50_mesa.json` and `/usr/share/vulkan/icd.d/*.json` in the Landlock RO allowlist. `-rebuild` skips Mesa reconfigure — use `mesa3d-dirclean` + build when toggling `LIBGLVND`/`OPENGL_GLX`; remove stale non-GLVND EGL/GLES libs.

## G-045 — raylib GL43 segfaults at IP 0 right after EGL init
Symptom: GL43 raylib logs `EGL 1.5 initialized`, then `segfault at 0 ip ...0000` (signal 11); or `EGL/egl.h` fails with `expected ')' before '*'` near `EGLAPIENTRYP`.
Fix 1: GLAD's khrplatform claims `__khrplatform_h_` but omits `KHRONOS_APIENTRY`, so `<EGL/egl.h>` after `rlgl.h` in the same TU fails — define `KHRONOS_APIENTRY` before the EGL include under `GRAPHICS_API_OPENGL_43`.
Fix 2: `platform_set_render_size()` calls `rlViewport`/`rlOrtho` via GLAD before `rlLoadExtensions` populated pointers; call it right after `eglMakeCurrent`, before any `rl*`/GL call.
GL43 links Wayland client/egl, EGL, atomic, libplayos, libc — not `libGL`/`libGLESv2`. SDK: `raylib-playos.pc` (ES3, `-lraylib`) vs `raylib-playos-gl43.pc` (`-lraylib-gl43 -lm`, `-DGRAPHICS_API_OPENGL_43`); image ships both `.so.600` libs. GL43 logs `OpenGL 4.3` backend and no S54 translation line.

## G-046 — Buildroot snapshot bump (S84)
- **host-python 3.14→3.15:** old `output/<t>/build/host-python-*` stamps leave `flit_core` uninstalled; remove old dirs and stale Python scripts in `host/bin`/`share/man` or clean output.
- **binutils 2.46:** `objcopy --target` is strict; use `--output-target=efi-app-x86_64`.
- **Embedded initramfs:** with `BR2_TARGET_ROOTFS_INITRAMFS=y`, never pass `-initrd` again — double unpack panics in `do_populate_rootfs` (`write error`).
- **Mesa 26.3.2:** old `libgallium-26.1.6.so`/`libz.so.*` can remain in target; remove stale libs. Expect OpenSSL 3.6.3→3.5.10; re-run update/TLS E2E instead of overriding.
- **Wi-Fi after S84 update:** ARP/beacons worked but unicast TCP timed out until reconnect from the Network screen; check association before blaming `sshd`.


## G-047 — SDL3 options, devd update bundles and Ally reboot (S104)

- **SDL3 virtual joystick silently off:** SDL 3.4.20's `SDL_VIRTUAL_JOYSTICK` is a
  `cmake_dependent_option(..., ON SDL_HIDAPI OFF)`. Setting `SDL_HIDAPI=OFF` forces the virtual
  joystick off even when `-DSDL_VIRTUAL_JOYSTICK=ON` is passed. Keep `SDL_HIDAPI=ON` with
  `SDL_HIDAPI_JOYSTICK=OFF`/`SDL_HIDAPI_LIBUSB=OFF`; verify `SDL_JOYSTICK_VIRTUAL 1`,
  no `SDL_JOYSTICK_HIDAPI`, and `SDL_AttachVirtualJoystick` in `nm -D libSDL3.so`. SDL3's
  `SDL_DEPS_SHARED` also hides Wayland/EGL/ALSA from NEEDED (dlopen), so assert drivers from
  the generated `SDL_build_config.h` (`scripts/check-sdl-framework.sh`), not from NEEDED.
- **`unsupported: unknown push op` on a dev update:** devd returns this (via `-5`) when the
  upload destination `/data/updates/<name>` already exists with a different SHA-256 (e.g. a
  failed earlier upload with the same filename). Remove the stale file on the device, then
  retry. A rootfs-only v1 bundle is rejected on A/B installs with `boot_ab_requires_v2`; build
  the bundle with the boot payload (`playos-dev update --from-squashfs …` without `--no-boot`).
- **SSH `reboot` does not restart the Ally:** it returns 0 but the device keeps running. Use
  the devd `reboot` request (init orderly reboot) or `playos-dev update --reboot`; after the
  reboot the slot reports health `good` and the image's `build-info` version (`dev` for local
  images), while `playos-dev slots` shows the bundle version until then.


## G-048 — SDK SDL3 framework export and Meson cross builds (S105)

- **Meson `sys_root` breaks SDK `.pc` paths:** setting `[properties] sys_root` in the cross
  file makes Meson export `PKG_CONFIG_SYSROOT_DIR`, so pkg-config prefixes already-absolute
  SDK paths (`-I$sysroot$SDK/frameworks/sdl3/include`). The SDK toolchain wrapper already
  carries the sysroot; omit `sys_root` and leave `PKG_CONFIG_SYSROOT_DIR` unset.
- **Static cross files cannot resolve the SDK path:** Meson does not expand `$SDK` and
  resolves relative tool paths from cwd. Keep `sdk/meson/playos-cross.ini.in` and have the
  build scripts substitute `@PLAYOS_SDK@` into `<build>/.playos-cross.ini`.
- **SDL-closure pcs contain literal `/usr` paths:** `freetype2.pc` has `libdir`, `includedir`
  and `Libs: -L/usr/lib`; `libunibreak.pc` has `includedir=/usr/include` and a stray leading
  `libunibreak:` line. Normalize vars + `-L/usr/lib`/`-I/usr/include` and drop the stray line;
  pkg-config suppresses default `-I/usr/include`/`-L/usr/lib`, so sysroot output can look empty.
- **Don't copy `libSDL3.a` or `.la` files:** the sysroot has `libSDL3.a` (~16 MB) and
  `libwebp.la`/`libsharpyuv.la`; export only `lib*.so*` plus dev symlinks.
- **`libzstd` package name is `libzstd`** (not `zstd`); the closure also needs `libpng` alias
  pc, `libsharpyuv` and `ogg`, and cglm is header-only with a synthetic `cglm.pc`.


## G-049 — SDL3 games and the playos_sdl bridge on PlayOS (S106)

- **`SDL_Init failed: Failed to create XKB context`:** libxkbcommon creates its default
  include path from `XKB_CONFIG_ROOT` (default `/usr/share/X11/xkb`) plus
  `$XDG_CONFIG_HOME/xkb`; PlayOS images ship neither `/usr/share/X11/xkb` nor xkb data.
  `playos_sdl_preinit()` sets `XDG_CONFIG_HOME` to the profile save dir and creates
  `<save>/xkb` (RW allowed) so the context succeeds. If you launch manually without
  preinit, set `XKB_CONFIG_ROOT` to an existing directory or create the xkb dir.
- **`SDL_Gamepad` never sees the virtual pad:** `SDL_UpdateJoysticks()` returns early
  while the joystick subsystem is uninitialized (`SDL_Init` must include
  `SDL_INIT_JOYSTICK`), and **gamepad state/events require `SDL_INIT_GAMEPAD`** (it
  installs `SDL_GamepadEventWatcher`). `SDL_INIT_JOYSTICK` alone only supports raw
  `SDL_Joystick`.
- **No joystick events though the game is foreground:** `SDL_PrivateJoystickShouldIgnoreEvent`
  drops joystick events when `SDL_HasWindows() && SDL_GetKeyboardFocus() == NULL`; PlayOS
  games do not get Wayland keyboard focus (input is libplayos). Set
  `SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1` before `SDL_Init`.
- **Compositor immediately logs `GAME_STARTING -> SHELL_FOREGROUND`:** SDL recreated the
  window because explicit `SDL_GL_*` 3.3 core attributes conflict with
  `SDL_CreateRenderer("opengl")` (the GL renderer asks for 2.1 and calls
  `SDL_RecreateWindow`); the old xdg_toplevel is destroyed and the new one is no longer
  classified as the game. Use `SDL_GL_CreateContext` for gl33 or let the renderer own the
  context.
- **Trigger axis range:** the virtual gamepad's gamepad mapping rescales raw
  −32768..32767 to gamepad 0..32767; map PlayOS trigger 0..1 to **−32768..32767**
  (rest `SDL_JOYSTICK_AXIS_MIN`), not 0..32767.
- **`playos-dev input button MODE` turns into R3:** devd's uinput pad registers
  `BTN_TL2`/`BTN_TR2`, shifting SDL's DB button indices relative to the Xbox 360 layout, so
  `rightstick:b10` resolves to `BTN_MODE`. Use a clean uinput layout for reserved-button
  tests (Recipe 20). This is a devd tooling quirk, not libplayos.
- **Emulator/QEMU/Intel shell `eglGetDisplay failed`:** adding `LIBGLVND`/GLX to the
  defconfig is not enough; `mesa3d` must be rebuilt clean (`mesa3d-dirclean`) so it
  installs `libEGL_mesa`/`libGLX_mesa` and `50_mesa.json` (G-044). Rebuilt for S104's
  emulator/QEMU/Intel outputs on 2026-12-25; `check-sdl-framework.sh` now asserts them.
- **Non-fatal Landlock denial:** Mesa prints `/usr/share/libdrm/amdgpu.ids: Permission
  denied` under the game sandbox; rendering works (non-fatal, not in the allowlist).

## G-050 — PlayOS fullscreen state and Taisei SDK cross-build traps (S107)

- **SDL3 window stays requested size in windowed mode (`Created a new window: 800x600 (windowed)`):** the PlayOS
  compositor sizes xdg_toplevels to the output on the initial configure but never sets the xdg fullscreen state,
  so SDL clears `SDL_WINDOW_FULLSCREEN` and a non-resizable window keeps its `window->floating` size;
  `SDL_GetWindowFlags()` never reports fullscreen. Game-side fix: with `PLAYOS_GAME_ID` on Wayland request
  `SDL_WINDOW_RESIZABLE` (accept the configure size) and treat an output-sized window as fullscreen (S107 patch;
  log `1920x1080 (fullscreen)`).
- **`cglm/types.h: No such file` with `-I.../sysroot/...`:** the cross file used Buildroot's `pkg-config` wrapper
  (injects `DEFAULT_PKG_CONFIG_SYSROOT_DIR`). Use host `/usr/bin/pkg-config` in the cross file; keep host/bin on
  PATH only for Meson/Python/ninja.
- **Meson links sysroot `libSDL3.a` instead of framework `libSDL3.so`:** Taisei sets project
  `default_library=static`; configure fresh with `-Ddefault_library=shared` and `-Dkoishi:default_library=static`
  (Taisei's own libs are explicit static). Reconfiguring an existing build dir keeps cached link args.
- **LTO/mimalloc/version traps:** older SDK exports had no `toolchain/lib/bfd-plugins/liblto_plugin.so`, so `ar`
  archived `-flto` objects without a symbol table (`plugin needed to handle lto object`) and links lost symbols;
  `-Db_lto=false` worked around it. `export-sdk.sh` now links the plugin relative to the SDK root and `smoke.sh`
  asserts an LTO compile/archive/link; the Taisei port now builds with LTO enabled (`b_lto=true`, revalidated).
  mimalloc wrap fails cross-configure → `-Dallocator=libc`; patched copy dirty → `.VERSION=1.4.6`, fetch the git
  tag (not a tarball), assert `Project version: 1.4.6`.
- **`Resource/Storage/Cache path` lines missing from the game log:** Taisei logs them before attaching
  `storage/log.txt`, and release console levels are alerts only; set `TAISEI_LOGLVLS_CONSOLE=+I` and
  `TAISEI_LOGLVLS_STDERR=+I` (S107 wrapper).


## G-051 — SDL3 port verification on the Ally: input injection, perf and bundle listing (S108)

- **START arrives as L3 / buttons mis-map with `playos-dev input`:** devd's synthetic uinput pad registers
  `BTN_TL2`/`BTN_TR2`, which shift the gamecontrollerdb button indices resolved by libplayos; the Xbox 360 DB
  entry then maps START to the wrong evdev code (observed `0x4000` = L3 instead of `0x10` = START). Use an
  exact-layout uinput pad (no extra TL2/TR2) for controller tests, or a real controller; `playos-dev input` is
  fine for smoke but not for menu/START semantics on Taisei.
- **Synthetic pad ignored while the built-in controller is bound:** `libplayos` `open_controller()` picks the
  first preferred gamepad in event order; the Ally's built-in `Microsoft X-Box 360 pad` (event6) wins over a
  later uinput pad. Unbind `echo 1-2:1.0 > /sys/bus/usb/drivers/xpad/unbind`, start the test pad, run, then
  rebind via `.../xpad/bind`.
- **Overlay/background test needs `KEY_PROG1`:** devd's `k_keys` has no `KEY_PROG1`/`F16`/`F17`; use a small
  uinput keyboard helper emitting `KEY_PROG1` (the compositor logs `reserved button 0x94 action=1` and moves to
  `PLAYOS_UI_FOREGROUND_WITH_GAME_BACKGROUND`; the game logs `PlayOS lifecycle: BACKGROUND`, `Audio suspended`
  and ends in `T (stopped)`). The same `KEY_PROG1` is stripped from game input.
- **`playos-dev perf` top-level is the shell scene:** it reported `scene: users`, ~1 fps while the game was
  running at 60 fps. Read the running game's entry under `games[]` (or compositor `PERF role=game`).
- **`games list` shows an entry twice:** the devd scan reads `<id>.old/manifest.json` too. Remove `.old` after
  verifying the new bundle.
- **Bridge wiring gotchas:** `playos_sdl_update()` must run once per frame before logic/input polling; call
  `playos_sdl_init()` after `SDL_INIT_GAMEPAD`; pause the SDL audio device on BACKGROUND/SUSPEND (Taisei added
  `audio_set_suspended`); call `playos_sdl_shutdown()` before the joystick subsystem is torn down. Add
  `libplayos.so.0` to the bundle NEEDED allowlist when linking `playos-sdl`.

## G-052 — PlayOS raylib port: render targets, camera re-apply, background (Sprint JC-A1)

- **Single-level RT / flip / camera:** `BeginTextureMode`/`EndTextureMode` have no stack; do not
  wrap the scene in a canvas RT (scale the cameras instead). Composite FBOs with a negative-height
  source rect; re-apply `BeginMode2D(screen_camera)` after `EndTextureMode`; `BLEND_MULTIPLIED`
  needs RT alpha 1.
- **Background:** keep calling `EndDrawing()` (Wayland pump), draw a cheap frame, `WaitTime(0.05)`
  and freeze the frame counter; `TERMINATE` saves + `CloseWindow()` + `return 0` within 2 s. Put
  lifecycle/save/audio helpers in `main.c` (file-static state), stateless shims in compat with a
  `cave_playos_` prefix. Test defines use `#if defined(...)` — define them only when ON.

## G-053 — PlayOS game pacing and FPS telemetry (Sprint JC-A1)

- `SetTargetFPS(60)` nanosleep pacing measured ~55.6 fps on the Ally; use
  `platform_playos_set_frame_pacing(VSYNC ? 1 : 0, 60.0)` + `SetTargetFPS(0)` on device (desktop
  keeps `SetTargetFPS(60)`) → `STATS 16.668 ms / 59.99 fps`, `FRAME n fps 60`.
- `GetFPS()` reads low when sampled once per second — log a wall-clock 60-frame window instead.
  `STATS avg_ms` is wall elapsed, so backgrounded time inflates it; read `games[]` in
  `playos-dev perf` for game metrics.

## G-054 — Porting a PSP/Vita raylib sample to PlayOS (same-directory layout, Sprint JC-A1)

- Same directory (root `CMakeLists.txt` + `manifest.json` + shims + `assets/icon.png`; reuse
  `vita/include/platforms/rlpsp_light2d.h`); old devd `0.3.49` lacks `games_deploy` → stage a
  deterministic ustar into `/data/games/<id>` + `playos-dev games launch`; pass
  `--build-dir build-playos-device` to `playos deploy/run`.
- Do not use raylib `TakeScreenshot()` on device (prefixes the read-only cwd) — use
  `playos-dev shot`. devd virtual-pad `BTN_DPAD_*` did not move menus: use `DPAD_Y`/`DPAD_X`
  axes and unbind the physical xpad (`1-2:1.0`) before `input attach`; overlay needs a uinput
  `KEY_PROG1` helper (G-051).
- Detailed steps and results: `RECIPES/23-port-psp-sample-to-playos.md`.

## G-055 — Keycloak 26.8 admin automation tokens, TOTP and cross-realm 403 (Sprint 120)

- **Service-account token gets 401 on Admin API:** Keycloak 26.8 requires the master client
  scope `kc-admin-api` (admin-audience mapper) on the client, and clients like `admin-cli`
  also set `client.use.lightweight.access.token.enabled: true`. Add both to the master
  service-account client (`playos-automation`) and map master realm role `admin`; otherwise
  `GET /admin/realms/master` returns `{"error":"HTTP 401 Unauthorized"}`.
- **Second/imported realms return 403** with a non-lightweight service-account token even
  when master `admin` is mapped (composite roles for realms imported by `kc.sh import` are
  not in the token). Setting `client.use.lightweight.access.token.enabled: true` makes the
  admin API work across all realms (seen in CI `TenantIsolationTests`).
- **Do not enable TOTP before creating the automation client:** `CONFIGURE_TOTP` on the
  admin breaks the password-grant admin token used by `lib.sh:admin_token()` and
  `tests/identity/test_contract.py`; the scripts/tests now prefer `client_credentials`
  (`KC_AUTOMATION_CLIENT_ID/SECRET`) with password fallback only for fresh installs.
  `apply-hardening.sh` is guarded by `CONFIRM_HARDENING=1`/`DRY_RUN=1`, creates/maps the
  client + scope + lightweight attribute, then sets master policies/events/TOTP and
  disables `admin-cli` direct grants. Keep the secret in `.env` (600), never logs.

## G-056 — Keycloak 26.8 read-only rootfs and realm-drift normalization (Sprint 120)

- **Read-only rootfs fails:** Keycloak 26.x auto-builds its Quarkus runner jar at start and
  writes `/opt/keycloak/lib/quarkus/transformed-bytecode.jar`; `read_only: true` exits with
  `Read-only file system`. Keep Keycloak's rootfs writable (documented exception; it still
  runs uid 1000, `cap_drop: ALL`, `no-new-privileges`, tmpfs `/tmp`). The one-shot
  `keycloak-tools` is writable too; Postgres/Caddy/Go services use read-only + tmpfs.
  Postgres entrypoint needs `CHOWN/DAC_OVERRIDE/FOWNER/SETGID/SETUID`; Caddy needs
  `NET_BIND_SERVICE`.
- **26.1 → 26.8 export drift** added built-ins (`kc-admin-api` scope, `AuthnContextClassRef`
  default scope, organization roles in `realm-management`, `idp_link` required action,
  required-action priority renumbering, `scimApiEnabled`, idp `types`/google issuer,
  webAuthn resident-key fields, `min`/`maxSecondaryAuthFailures`, `playos-publisher` in
  `roles.client`, component defaults). The template was updated for the stable fields;
  `filter-realm.jq` normalizes version-dependent built-ins (strip `kc-admin-api`/
  `AuthnContextClassRef`, org roles, empty `consent.screen.text`/`user`, `idp_link`,
  required-action `priority`, ID-scoped component defaults, SMTP password). Re-render +
  check drift twice after any Keycloak minor upgrade. `playos-publisher` is created from
  the rendered template by `apply-secrets.sh` when `PUBLISHER_CLIENT_SECRET` is set.

## G-057 — Hosted marketplace deploy on the VPS (Sprint 118)

- **Ownership:** `marketplaced` runs as uid/gid `65532` (S120). `/srv/marketplace` must
  be `chown -R 65532:65532` (dirs 755) and `identity/marketplace/store-key.sec` owned
  `65532:65532` mode `600` (parent `marketplace/` root `700`); otherwise the bind-mounted
  seed is unreadable or package writes fail. `security-audit.sh` fails on wrong owner/mode.
- **`nofail` mount trap:** if the Hetzner volume fails to mount, `/srv/marketplace` is a
  directory on the root filesystem and Docker would write blobs there. Check `findmnt`
  (separate ext4 source, not `/dev/sda1`) before starting; audit checks mount and <80% use.
- **Required compose interpolation:** adding `DATABASE_URL: …${PLAYOS_MARKETPLACE_DB_PASSWORD:?…}`
  makes every `docker compose` command fail until the password is in `.env`/CI/
  `test-public-local.sh`; append it silently to VPS `.env` before pulling, and pass it to
  `postgres` env for fresh-cluster init (`02-cloud-service-dbs.sh`).
- **`playos store verify --key` expects a path**, not the base64 key string: passing the
  base64 directly returns `key_unreadable: No such file or directory`; write the public
  key (base64 text or 32 raw bytes) to a file and pass `--key /path/file`. To verify item
  hashes place the downloaded package under its catalog filename in the store dir.
- **Store key install:** generate on the workstation with `playos store keygen <dir>
  --json`; transfer only the seed via stdin/scp (never `cat`), keep an offline copy, and
  record only `public_key_b64`/fingerprint; S24-T9 uses `official` / `PlayOS Store` /
  `https://store.playos.dev/api/v1/marketplace/catalog.json` / key `iowa/PpxkcHy9mxvqGNwrDw4ca5Wix7wTx24vnLsyqo=`.
- **413 test:** don't upload 1 GiB; temporarily set `PLAYOS_MARKETPLACE_MAX_UPLOAD_BYTES=1024`
  in `.env`, recreate `marketplaced`, test, remove the line and recreate (verify catalog
  persists). 403 needs a token from an allowed client without publisher (e.g. `playos-web`
  player), not `playos-device` (not in `PLAYOS_MARKETPLACE_CLIENTS` → 401).

## G-058 — VPS Caddyfile bind mount pins the inode after `git pull` (Sprint 133)

- **Symptom:** `/opt/playos-cloud/identity/proxy/Caddyfile` on the host shows the new
  routes, `caddy reload --config /etc/caddy/Caddyfile` logs `config is unchanged`, and the
  live host still returns the old fallback (e.g. `store.playos.dev/` 404 after the S133
  portal deploy). `docker compose exec caddy cat /etc/caddy/Caddyfile` shows the **old**
  file even though the host path is updated.
- **Cause:** the Caddy container bind-mounts a single file (`./proxy/Caddyfile ->
  /etc/caddy/Caddyfile`). `git pull` replaces the host file by rename (new inode); a
  single-file bind mount stays attached to the old inode.
- **Fix:** restart the container so Docker re-binds the host path:
  `docker compose restart caddy` (or `docker compose up -d --force-recreate caddy`), then
  verify `docker compose exec caddy grep handle /etc/caddy/Caddyfile` and the live route.
  Directory bind mounts do not have this problem; only single-file mounts pin the inode.

## G-059 — Sandboxed game has network but DNS fails `EAI_AGAIN` (Sprint 134)

- **Symptom:** `cloud-demo` cloud save/leaderboard calls keep reporting
  `offline:true` even with a linked account and a working VPS; an in-game probe prints
  `getaddrinfo("auth.playos.dev", ...) -> -3 (Try again)` while root `nc`/`curl` succeeds.
  Ticket acquisition over `PLAYOS_ACCOUNT_FD` still works (it does not need DNS).
- **Cause:** `/etc/resolv.conf` is a symlink to `/run/resolv.conf` (dhcpcd writes it).
  Landlock matches the resolved inode, and the `/etc` directory rule does not cover the
  symlink target, so musl's resolver cannot read the nameserver list inside the game
  sandbox and `getaddrinfo()` returns `EAI_AGAIN`.
- **Fix:** optional read-only single-file Landlock rule for `/run/resolv.conf`
  (`resolv_conf` field on `struct playos_landlock_paths`, set to `/run/resolv.conf` in
  `playos_security_apply_landlock()`; `playos-init` `f20d296`); `test_security` asserts
  the file is readable and a sibling file is still denied. Remember this class of trap
  when adding a Landlock path: a symlink inside an allowed directory that points outside
  it is **not** covered.

## G-060 — Leaderboard/achievement definitions are not provisioned; `import-def` needs points+target (Sprint 134 follow-up / 136)

- **Symptom:** a game with a linked account still gets `offline:true` from
  `playos_leaderboard_*` / `playos_achievement_*` while cloud saves go online. The
  service answers `404 {"error":"unknown_title"}`: no definitions are registered for
  `(tenant, title)` — `leaderboard_defs`/`achievement_defs` are empty on the live stack
  because nothing imports them when a package is published (`playos-marketplace` only
  stores the manifest JSONB).
- **Import command** (admin CLI, file must be readable inside the container; entrypoint
  is the daemon binary, so `import-def` is the first argument):
  ```sh
  docker compose --env-file versions.lock --env-file .env run --rm --no-deps \
    -v /abs/manifest.json:/tmp/manifest.json:ro leaderboardd \
    import-def --tenant playos --title <app-id> --manifest /tmp/manifest.json
  ```
  (same for `achievementd`). Import is an idempotent upsert per `(tenant, title)`; changing
  `score_type`/`order`/`min`/`max` on an existing board id is rejected.
- **`achievementd` strictness (fixed in S136):** `ParseManifest` used to require `points`
  AND `target` on every achievement while the SDK validator made them optional and the
  published `cloud-demo` 1.0.1 manifest omits `target` for `first-run` → import failed
  with `achievement[0] requires points and target`. Sample fixed in `playos-samples`
  `10eb7ae` (`target: 1`); S136 (`playos-cloud` `b41ebf3`) defaults omitted `points`→0 /
  `target`→1 on the server, and the SDK validator + `game-manifest-v1.json` now require
  `leaderboards[].min`/`max` and `achievements[].points`/`target` for new publishes
  (`playos-tools` `1c76d1e`).
- **Provisioning from the catalog (S136):** run `identity/scripts/sync-cloud-defs.sh`
  (`--dry-run`, `--app`, `--tenant`) after publishing; it reads the latest published
  manifest per app from `playos_marketplace.packages` and calls
  `leaderboardd`/`achievementd import-def` in a throwaway container. The docs previously
  showed `run … leaderboardd /usr/local/bin/leaderboardd import-def …` — with the
  Dockerfile `ENTRYPOINT` that starts the server instead of importing; the working form
  is `run --rm --no-deps -T -v <manifest>:/tmp/playos-manifest.json:ro leaderboardd
  import-def …`.
- **Verify online:** with definitions imported, a ticket-authenticated call returns real
  JSON (no `offline:true`): e.g. `submit high 100` → `{"improved":true,"personal_best":100,
  "rank":1,…}`, `get high` → `{"entries":[…,"is_me":true],"total":1}`, achievements list
  shows `unlocked_at`/`progress`.
