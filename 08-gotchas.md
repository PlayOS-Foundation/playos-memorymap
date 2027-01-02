# 08 — Gotchas & Lessons Learned

> **scope** index of accumulated traps and lessons, one row per symptom · **last-verified** 2027-01-02 · **source of truth** observed behaviour on QEMU/Ally; full entries in [`GOTCHAS/`](GOTCHAS/01-g001-g010.md) · **cost** ~3.4k tokens

Do not read top to bottom: scan the index, find your symptom, jump to the `G-###` entry.

Full `G-###` write-ups are split across ten-entry pages under `GOTCHAS/` (each under the token budget); this file is the index. New entries follow [`RECIPES/10-add-gotcha.md`](RECIPES/10-add-gotcha.md).

## Index

| ID | Symptom you can grep for | Keywords | Destination |
|---|---|---|---|
| G-001 | "blue screen" after a shell abort; NULL listener slot | wl_shm byte order `B,G,R`; "shell role already taken"; append-only logs; "Suspended" still reads input; USB boots installed system | [G-001](GOTCHAS/01-g001-g010.md#g-001) |
| G-002 | recovery / no-GPU boot → blue screen; compositor crash-loop | `playos.renderer=pixman`, `playos.noshell=1`; GL client can't run on pixman; SimplEDRM; headless backend needs renderer; cmdline read before `/proc`; "rendering and recovery" | [G-002](GOTCHAS/01-g001-g010.md#g-002) |
| G-003 | crash log stops before the crash; compositor "stopped after DRM modeset" | child stderr block-buffered; LD_PRELOAD fault-logger; `rip=0x0` NULL fn pointer | [G-003](GOTCHAS/01-g001-g010.md#g-003) |
| G-004 | boot from USB boots the installed system; live USB not live | `EFI/playos/live-usb` marker; `BootCurrent` unusable; efivarfs not auto-mounted; live boot reads installed boot.json | [G-004](GOTCHAS/01-g001-g010.md#g-004) |
| G-005 | device never idles; analog sticks never quiet | raw evdev is not an activity signal; skipping a frame skips raylib pacing | [G-005](GOTCHAS/01-g001-g010.md#g-005) |
| G-006 | code change has no effect on device; stale binary in image | `<pkg>-rebuild`; linux-firmware needs `-rebuild` not `-reinstall`; new Kconfig pulls OpenSSL | [G-006](GOTCHAS/01-g001-g010.md#g-006) |
| G-007 | installer can't release /EFI; mkfs.fat "failed" | `nvme0n1p1` vs `nvme0n1`; mkfs refuses mounted device; keep tools' stderr | [G-007](GOTCHAS/01-g001-g010.md#g-007) |
| G-008 | installer handoff stalls 2 s then aborts; "shell role already taken" | ack before teardown; role freed on socket close; do not tear session down to install | [G-008](GOTCHAS/01-g001-g010.md#g-008) |
| G-009 | installer screen drawn over Settings; previous frame visible | render_begin_frame; layout conventions in playos-shell-spec | [G-009](GOTCHAS/01-g001-g010.md#g-009) |
| G-010 | reserved button hold never fires; no hold gesture | momentary pulse (KEY_F16 / KEY_PROG1); log lines come from query not event | [G-010](GOTCHAS/01-g001-g010.md#g-010) |
| G-011 | USB stack gone after Kconfig edit; ESP not found at first scan | silent dependency drop; `/data` mounts wrong partition; squashfs read-only; `/tmp` must be tmpfs | [G-011](GOTCHAS/11-g011-g020.md#g-011) |
| G-012 | black screen after launch | wlroots 0.20 from /opt/playos-deps; wayland-protocols >= 1.47; compositor-ready | [G-012](GOTCHAS/11-g011-g020.md#g-012) |
| G-013 | no audio in game; silent game | ALSA card 0 HDMI vs card 1 speakers; one PCM owner; `pcmC1D0p`; ADR-0007 | [G-013](GOTCHAS/11-g011-g020.md#g-013) |
| G-014 | game exec fails; sandbox denies launch | Sprint 12; no_new_privs → Landlock → setuid → seccomp → exec; /etc/group overlay; dynamic games need /lib | [G-014](GOTCHAS/11-g011-g020.md#g-014) |
| G-015 | edit has no effect / wrong repo edited | refdistro src symlinks; local packages rsync once; versions.lock pins; control.sock perms | [G-015](GOTCHAS/11-g011-g020.md#g-015) |
| G-016 | test_security hangs or aborts; compositor ctest "has no tests" | exit codes not assert(); mdbook broken link fails | [G-016](GOTCHAS/11-g011-g020.md#g-016) |
| G-017 | QEMU/host passing is not done | hardware validation gate; MVP smoke test; Sprint 14 | [G-017](GOTCHAS/11-g011-g020.md#g-017) |
| G-018 | installer worker never starts; mount EINVAL | S14.5; name lookup ambiguous; device paths not normalised; mountpoints are preconditions | [G-018](GOTCHAS/11-g011-g020.md#g-018) |
| G-019 | autostarted game never shown; "unclaimed surface" | S15-T7; compositor running ≠ session ready; empty logs in killed QEMU; two GPUs; no evdev | [G-019](GOTCHAS/11-g011-g020.md#g-019) |
| G-020 | Wi-Fi "scan failed" though the request succeeded | `playos_trusted_*` returns 0 = success, -1 = error; standalone probe | [G-020](GOTCHAS/11-g011-g020.md#g-020) |
| G-021 | redaction leaks first letter of every SSID | assert on pixels, not by eye; measure text start | [G-021](GOTCHAS/21-g021-g030.md#g-021) |
| G-022 | layout bugs invisible in code — screenshot the UI | type size, signal bars, passphrase mask, hint line | [G-022](GOTCHAS/21-g021-g030.md#g-022) |
| G-023 | touchscreen driver=NONE; menuconfig "enabled" but driver off | minimal full config hides Kconfig defaults; read the driver symbol, not the menuconfig | [G-023](GOTCHAS/21-g021-g030.md#g-023) |
| G-024 | no input in game; compositor gets zero input devices | `WLR_BACKENDS=drm` replaces auto-detection → no libinput; emulator receives nothing | [G-024](GOTCHAS/21-g021-g030.md#g-024) |
| G-025 | wlr_scene hit-test finds nothing; toplevels=0 while rendering | clients are not Wayland surfaces; input via evdev, not wl_touch | [G-025](GOTCHAS/21-g021-g030.md#g-025) |
| G-026 | deploy silently didn't happen; old binary still running | pkill -f matches own cmdline; background process dies with the call; compare hashes | [G-026](GOTCHAS/21-g021-g030.md#g-026) |
| G-027 | black screen, hung session after a game fails to start | game-foreground with no surface; killing the game does not recover; reboot recovery | [G-027](GOTCHAS/21-g021-g030.md#g-027) |
| G-028 | overlay button stops working after restarting the compositor | reboot, don't restart the compositor; overlay never re-registers | [G-028](GOTCHAS/21-g021-g030.md#g-028) |
| G-029 | `reboot` reports success and does nothing | busybox reboot returns immediately; `reboot -f` works | [G-029](GOTCHAS/21-g021-g030.md#g-029) |
| G-030 | raylib change has no effect; game runs but never sees input | `/usr/lib/libraylib.so` from playos-raylib, not the shell; `playos-raylib-rebuild` | [G-030](GOTCHAS/21-g021-g030.md#g-030) |
| G-031 | freshly installed device unreachable over Ethernet | dhcpcd `-Z en* -Z eth*` blocked the wired lease; metric 2000 | [G-031](GOTCHAS/31-g031-g040.md#g-031) |
| G-032 | LVGL build fails; red/blue come out swapped | env_support must stay; lv_conf.h location; LV_USE_DRAW_SW_ASM; RGB888 is BGR | [G-032](GOTCHAS/31-g031-g040.md#g-032) |
| G-033 | button presses dropped at random; focus does not move | edge vs level; use shell_input_button_held for periodic reads | [G-033](GOTCHAS/31-g031-g040.md#g-033) |
| G-034 | undefined references / syntax errors from a truncated commit | 87%-smaller file; check-large-deletions.sh; detached HEAD via symlink | [G-034](GOTCHAS/31-g031-g040.md#g-034) |
| G-035 | OSK text entry does nothing, no error | S17 OSK; weak symbol resolved to NULL; C_VISIBILITY_PRESET hidden; wayland-scanner `since` ordering | [G-035](GOTCHAS/31-g031-g040.md#g-035) |
| G-036 | any client can claim the shell/overlay role; only "role already taken" is checked | `playos_manager_v1` bind, `SO_PEERCRED`, socket `0666`, uid 1001 | [G-036](GOTCHAS/31-g031-g040.md#g-036) |
| G-037 | QEMU framebuffer is black although the shell booted | default stdvga Virtual-1; `Atomic commit failed: Out of memory`; `present zero-copy=0`; use virtio-gpu | [G-037](GOTCHAS/31-g031-g040.md#g-037) |
| G-038 | devd accepts TCP but never answers when init-spawned | empty client slot fd 0 = `/dev/console`; initialize fds to -1; retry TCP after lo | [G-038](GOTCHAS/31-g031-g040.md#g-038) |
| G-039 | clock shows a wrong year | date, RTC, NTP | [G-039](GOTCHAS/31-g031-g040.md#g-039) |
| G-040 | fresh install offers its own version | boot.json 0.1.0, build-info | [G-040](GOTCHAS/31-g031-g040.md#g-040) |
| G-041 | update "internal error", running slot corrupted | /EFI mountpoint, boot.json, active slot | [G-041](GOTCHAS/41-g041-g050.md#g-041) |
| G-042 | desktop GLSL 330 shader falls back to default on PlayOS | shader, translation, SHADER log | [G-042](GOTCHAS/41-g041-g050.md#g-042) |
| G-043 | QEMU emulator: bad playos_overlay_v1 version | stale packages, protocol | [G-043](GOTCHAS/41-g041-g050.md#g-043) |
| G-044 | EGL/Vulkan works as root, fails sandboxed | glvnd, Vulkan ICD, Landlock | [G-044](GOTCHAS/41-g041-g050.md#g-044) |
| G-045 | raylib GL43 segfaults at IP 0 right after EGL init; `KHRONOS_APIENTRY` errors | GLAD, khrplatform, load order, libraylib-gl43, `eglGetProcAddress`, no libGL/GLESv2 | [G-045](GOTCHAS/41-g041-g050.md#g-045) |
| G-046 | Buildroot bump: missing `flit_core`, `objcopy` "file format not recognized", QEMU panic `write error` in `do_populate_rootfs`, stale Mesa libs | host-python 3.15 stamps, binutils 2.46 `--output-target`, embedded initramfs vs `-initrd`, OpenSSL 3.5.10, S84 Wi-Fi reconnect | [G-046](GOTCHAS/41-g041-g050.md#g-046) |
| G-047 | SDL3 built without desktop GL / virtual joystick; `unknown push op` on update; SSH `reboot` does nothing | `SDL_HIDAPI` gates `SDL_VIRTUAL_JOYSTICK`; assert `SDL_build_config.h`; stale same-name bundle in `/data/updates`; use devd `reboot` | [G-047](GOTCHAS/41-g041-g050.md#g-047) |
| G-048 | SDK Meson build fails with `-I.../sysroot/.../sdk/...`; `pkg-config` can't find framework pcs; export fails on `/usr` paths | Meson cross file must not set `sys_root` (PKG_CONFIG_SYSROOT_DIR); cross-file template resolved per build; normalize literal `/usr`, `-L/usr/lib`, `-I/usr/include`; `libunibreak:` line | [G-048](GOTCHAS/41-g041-g050.md#g-048) |
| G-049 | SDL3 game: `Failed to create XKB context`; `SDL_Gamepad` never updates; no joystick events; window drops to shell; `MODE` inject becomes R3; emulator shell `eglGetDisplay failed` | bridge creates `$XDG_CONFIG_HOME/xkb`; `SDL_INIT_GAMEPAD`; `SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS=1`; don't mix 3.3 GL attrs with `SDL_CreateRenderer`; Mesa GLVND needs `mesa3d-dirclean`; devd uinput DB index shift (TL2/TR2) | [G-049](GOTCHAS/41-g041-g050.md#g-049) |
| G-050 | SDL3 fullscreen window stays 800x600 windowed on PlayOS; Taisei SDK build resolves sysroot `libSDL3.a`, LTO/mimalloc fails, `cglm/types.h` double sysroot | PlayOS compositor no xdg fullscreen state; `SDL_WINDOW_RESIZABLE`; `default_library=shared`; SDK `bfd-plugins` LTO plugin; `allocator=libc`; host `pkg-config`; `.VERSION` | [G-050](GOTCHAS/41-g041-g050.md#g-050) |
| G-051 | SDL3 port on Ally: START arrives as L3, no controller input with devd pad, `games list` duplicate, `playos-dev perf` shows 1 fps shell scene, overlay toggle needs KEY_PROG1 | clean-layout uinput pad, unbind xpad `1-2:1.0`, `.old` manifest scan, `games[]` perf entry, uinput keyboard helper | [G-051](GOTCHAS/51-g051-g060.md#g-051) |
| G-052 | PlayOS raylib port: lightmap RT disappears/mirrored, backgrounded game killed, lifecycle in compat cannot save | single-level `BeginTextureMode`, negative-height RT composite, re-apply screen camera after `EndTextureMode`, keep `EndDrawing()` while backgrounded, lifecycle helpers in main.c | [G-052](GOTCHAS/51-g051-g060.md#g-052) |
| G-053 | PlayOS game runs ~55 fps with `SetTargetFPS(60)`; `FRAME` fps reads low; `STATS` averages down after the overlay | backend frame pacing hook (`platform_playos_set_frame_pacing`), `SetTargetFPS(0)`, wall-clock 60-frame fps log, `STATS` is wall time | [G-053](GOTCHAS/51-g051-g060.md#g-053) |
| G-054 | Porting a PSP raylib sample to PlayOS: old devd `not_a_dev_device`, `TakeScreenshot` fails, virtual-pad D-pad dead, `CAVE_TEST=0` enables tests | manual ustar staging, `playos-dev shot`, `DPAD_Y/X` axes + xpad unbind, define test macros only when ON | [G-054](GOTCHAS/51-g051-g060.md#g-054) |
| G-055 | Keycloak 26.8 automation token gets 401/403; scripts fail after admin TOTP; second-tenant API 403 | `kc-admin-api` client scope, `client.use.lightweight.access.token.enabled`, `client_credentials`, `CONFIGURE_TOTP`, admin-cli direct grants | [G-055](GOTCHAS/51-g051-g060.md#g-055) |
| G-056 | Keycloak container exits "Read-only file system: /opt/keycloak/lib/quarkus/transformed-bytecode.jar"; 26.8 export drift | read-only rootfs exception (Quarkus auto-build), `AuthnContextClassRef`/`kc-admin-api`/org roles/`idp_link`/priority normalization | [G-056](GOTCHAS/51-g051-g060.md#g-056) |
| G-057 | `store.playos.dev` deploy: marketplaced can't write/read key; `nofail` volume writes to root; compose fails missing env; `playos store verify --key <b64>` fails | non-root 65532 `/srv/marketplace` + store-key 600, mount guard, `PLAYOS_MARKETPLACE_DB_PASSWORD` in compose/CI/test-local, `--key` wants a file path | [G-057](GOTCHAS/51-g051-g060.md#g-057) |
| G-058 | VPS `git pull` done but Caddy still serves old routes / store portal 404; `caddy reload` says "config is unchanged" | single-file bind mount pins inode; `docker compose restart caddy` after pull | [G-058](GOTCHAS/51-g051-g060.md#g-058) |
| G-059 | Game has network but cloud calls stay `offline:true`; `getaddrinfo` fails `EAI_AGAIN` in the sandbox | `/etc/resolv.conf` symlink to `/run/resolv.conf`; Landlock rule on symlink target; `playos-init` `f20d296` | [G-059](GOTCHAS/51-g051-g060.md#g-059) |
| G-060 | `achievementd import-def` fails `requires points and target`; leaderboard/achievement calls stay `offline:true` (404 `unknown_title`) | definitions not provisioned from the catalog; `import-def` compose-run usage; achievement defaults (S136) | [G-060](GOTCHAS/51-g051-g060.md#g-060) |
| G-061 | game audio silent after wake; tone/music stops after suspend even though log says RESUME | s2idle resets CS35L41/HDA; close/reopen audio device on `PLAYOS_LIFECYCLE_RESUME` (`8085cb4`) | [G-061](GOTCHAS/61-g061-g070.md#g-061) |
| G-062 | game segfaults in `libraylib` during XM playback; `jar_xm_tick` crash | malformed XM restart position; `row_loop_count` OOB; clamp in `jar_xm_load_module` (`1205462`) | [G-062](GOTCHAS/61-g061-g070.md#g-062) |
| G-063 | Wi‑Fi connected with IP after resume but SSH/ping time out; only UDP beacon gets out | s2idle TX-only mt7921e; post-resume must ARP-probe gateway and restart stack (`playos-init` `8fca4c7`) | [G-063](GOTCHAS/61-g061-g070.md#g-063) |
