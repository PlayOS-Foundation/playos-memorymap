# INTENTS — symptom or question → where the answer is

> **scope** the lookup table an agent uses when the task is stated as a symptom, not a file ·
> **last-verified** 2027-01-02 · **source of truth** the destinations it points at ·
> **cost** ~2.4k tokens

Use this when you know *what you observe* but not *which document owns it*. Grep the Keyword
column if the table is not enough; `08-gotchas.md` has its own index keyed the same way.

## Task-shaped asks

| I am asked to… | Destination |
|---|---|
| run the tests / check it still builds | [`RECIPES/01-run-host-tests.md`](RECIPES/01-run-host-tests.md) |
| build the compositor here | [`RECIPES/02-build-compositor-host.md`](RECIPES/02-build-compositor-host.md) |
| build/boot an image in QEMU | [`RECIPES/03-build-qemu-image.md`](RECIPES/03-build-qemu-image.md) |
| put an image on the Ally | [`RECIPES/04-build-and-flash-ally.md`](RECIPES/04-build-and-flash-ally.md) — destructive, needs authorization |
| prove a change is on the device | [`RECIPES/05-verify-on-ally.md`](RECIPES/05-verify-on-ally.md) |
| get a commit into the image | [`RECIPES/06-bump-versions-lock.md`](RECIPES/06-bump-versions-lock.md) |
| extend `libplayos` | [`RECIPES/08-add-public-api-symbol.md`](RECIPES/08-add-public-api-symbol.md) |
| write down a trap I just hit | [`RECIPES/10-add-gotcha.md`](RECIPES/10-add-gotcha.md) |
| know what is done / next / parked | [`STATUS.md`](STATUS.md) |
| know which commits the image contains | [`STATUS.md`](STATUS.md) §Pins vs HEAD, then `versions.lock` |
| know why an architecture choice exists | [`ADRS.md`](ADRS.md) |
| know where a feature lives | [`03-repositories.md`](03-repositories.md) |
| know how to phrase a commit | [`06-conventions.md`](06-conventions.md) |
| build the Taisei port / a ported SDL3 game bundle | [`RECIPES/21-taisei-sdk-port.md`](RECIPES/21-taisei-sdk-port.md) |
| port a new SDL3 game with the SDK | [`RECIPES/22-sdl3-porting.md`](RECIPES/22-sdl3-porting.md) |
| bootstrap a human | [`ONBOARDING.md`](ONBOARDING.md) |
| judge code quality, or find what to fix first | [`CODE-REVIEW.md`](CODE-REVIEW.md) — grades per module, ranked fixes |

## Symptom-shaped asks

| Symptom / question | Keyword | First stop | Gotchas |
|---|---|---|---|
| screen is black, game never shows | black screen, first frame | [`RECIPES/09-debug-black-screen.md`](RECIPES/09-debug-black-screen.md) | G-012, G-027, G-037 |
| devd accepts but never replies; CLI times out | playos-devd, init-spawned, console fd | [`RECIPES/13-dev-companion.md`](RECIPES/13-dev-companion.md) | G-038 |
| the clock is wrong, or jumps after suspend; TLS says certificate not valid | date, RTC, NTP, clock | [`08-gotchas.md`](08-gotchas.md) | G-039 |
| update offered right after a fresh install | boot.json default, build-info | [`08-gotchas.md`](08-gotchas.md) | G-040 |
| VPS git pull but Caddy routes/portal still old; reload says "config is unchanged" | Caddyfile, single-file bind mount, inode, restart caddy | [`08-gotchas.md`](08-gotchas.md) | G-058 |
| game cloud saves/leaderboards stay `offline:true`, DNS fails in sandbox | getaddrinfo, EAI_AGAIN, resolv.conf, Landlock | [`08-gotchas.md`](08-gotchas.md) | G-059 |
| game cloud saves online but leaderboard/achievements stay `offline:true` (404 `unknown_title`); `import-def` fails points+target | definitions provisioned from catalog, `import-def` compose run, achievement defaults | [`08-gotchas.md`](08-gotchas.md) | G-060 |
| update fails "internal error" and the running slot breaks | /EFI mountpoint, boot.json, active slot | [`08-gotchas.md`](08-gotchas.md) | G-041 |
| the UI vanished after a transition | overlay, handoff, foreground | [`08-gotchas.md`](08-gotchas.md) | G-008, G-027 |
| colours are wrong, red and blue swapped | BGR, XBGR8888, wl_shm | [`08-gotchas.md`](08-gotchas.md) | G-001, G-032 |
| desktop GLSL 330 shader falls back to default shader on device | GLSL 330 translation, shader, SHADER log | [`08-gotchas.md`](08-gotchas.md) | G-042 |
| raylib GL43 segfaults at IP 0 after EGL init / `KHRONOS_APIENTRY` compile errors | GLAD, load order, libraylib-gl43, EGL desktop context | [`08-gotchas.md`](08-gotchas.md) | G-045 |
| QEMU emulator shell crash-loop: `invalid version for global playos_overlay_v1` | stale QEMU packages, local rebuild | [`08-gotchas.md`](08-gotchas.md) | G-043 |
| an LVGL screen draws nothing | texture, RGBA, hidden visibility | [`08-gotchas.md`](08-gotchas.md) | G-032, G-035 |
| no input reaches the game | input, libinput, seat | [`07-security.md`](07-security.md) | G-024, G-025, G-033 |
| d-pad or buttons map wrongly on the Ally | ABS_HAT, hid-asus, mapping | ADR-0009 + `09-next-steps.md` | G-033 |
| a held button never fires | momentary pulse, KEY_PROG1 | [`08-gotchas.md`](08-gotchas.md) | G-010 |
| B does not quit / pause menu misbehaves | overlay, hold-A, focus list | [`08-gotchas.md`](08-gotchas.md) | G-010, G-033 |
| audio silent, or the device is busy | ALSA, PCM, card order | ADR-0007 | G-013 |
| Wi-Fi does not come up at boot | mt7921e, mt7922, race | ADR-0012 + `09-next-steps.md` | G-020 |
| Wi-Fi scan "failed" though the call returned 0 | `playos_trusted_*` return codes | [`08-gotchas.md`](08-gotchas.md) | G-020 |
| freshly installed device has no wired network | dhcpcd, metric, `-Z en*` | [`08-gotchas.md`](08-gotchas.md) | G-031 |
| shell sits at ~8 fps | idle, damage, pacing | [`STATUS.md`](STATUS.md) §Settled — idle policy, not a bug | — |
| code change has no effect on the device | stale image, rebuild, symlink | [`RECIPES/07-rebuild-stale-package.md`](RECIPES/07-rebuild-stale-package.md) | G-006, G-015, G-030 |
| the game never gets the foreground | first frame, state machine | [`08-gotchas.md`](08-gotchas.md) | G-019, G-027 |
| the session hangs after a crash | supervisor, restart | [`08-gotchas.md`](08-gotchas.md) | G-027, G-028 |
| `reboot` reports success and does nothing | busybox, `reboot -f` | [`08-gotchas.md`](08-gotchas.md) | G-029 |
| recovery screen appears | rollback, boot.json, strikes | ADR-0011 | G-002 |
| install fails or stalls | installer, worker, payload | ADR-0010 | G-007, G-008, G-018 |
| boot got slower | boot timeline, initramfs | `09-next-steps.md` §Residuals + `scripts/boot-timeline.sh` | G-004 |
| touchscreen absent though the driver looks enabled | Kconfig default, driver=NONE | [`08-gotchas.md`](08-gotchas.md) | G-023 |
| a file in a commit is 87 % smaller than it should be | truncation, guard script | [`08-gotchas.md`](08-gotchas.md) | G-034 |
| OSK text entry does nothing, no error | weak symbol, wayland-scanner | [`08-gotchas.md`](08-gotchas.md) | G-035 |
| a deploy "succeeded" but the old binary runs | pkill, background process | [`08-gotchas.md`](08-gotchas.md) | G-026 |
| host/QEMU green treated as "done" | hardware gate | `09-next-steps.md` | G-017 |
| sandbox seems inactive | Landlock, seccomp, peercred | [`07-security.md`](07-security.md) + `RECIPES/05` log signals | G-014 |
| a game can read something it should not | allowlist, Landlock | `07-security.md` — never add a path without a spec update + test | — |
| "why not PipeWire / RAUC / D-Bus / SDL" | ADR | [`ADRS.md`](ADRS.md) | — |
| two protocol XML copies differ | mirror, sync | `03-repositories.md` §Two shared wire contracts | — |
| SDL3 window stays 800x600 windowed; fullscreen flag missing on PlayOS; Taisei SDK build hits sysroot `libSDL3.a`, LTO, mimalloc or pkg-config | Taisei, fullscreen, xdg_toplevel, default_library, b_lto, allocator=libc | `08-gotchas.md` + [`RECIPES/21-taisei-sdk-port.md`](RECIPES/21-taisei-sdk-port.md) | G-050 |
| SDL3 port controller input wrong (START=L3), devd pad ignored, overlay toggle, perf shows shell scene, games list duplicate | Taisei, uinput pad, xpad unbind, KEY_PROG1, games[], .old | `08-gotchas.md` + [`RECIPES/22-sdl3-porting.md`](RECIPES/22-sdl3-porting.md) | G-051 |
| PlayOS raylib game: lightmap RT gone/mirrored, backgrounded game killed, lifecycle wrapper can't save | BeginTextureMode, RT flip, EndDrawing, screen camera | [`08-gotchas.md`](08-gotchas.md) | G-052 |
| PlayOS game runs ~55 fps instead of 60; FRAME fps reads low; STATS drops after overlay | SetTargetFPS, nanosleep, frame pacing, GetFPS | [`08-gotchas.md`](08-gotchas.md) | G-053 |
| Porting a PSP/raylib sample to PlayOS: old devd deploy fails, TakeScreenshot fails, virtual-pad D-pad dead, test arm enabled at =0 | manual ustar, playos-dev shot, DPAD_Y/X, xpad unbind | `08-gotchas.md` + [`RECIPES/23-port-psp-sample-to-playos.md`](RECIPES/23-port-psp-sample-to-playos.md) | G-054 |
| Keycloak admin automation token 401/403, scripts fail after TOTP, second-tenant 403 | kc-admin-api, lightweight token, client_credentials, CONFIGURE_TOTP | `08-gotchas.md` + `playos-cloud/docs/security-hardening.md` | G-055 |
| Keycloak read-only container exits (`transformed-bytecode.jar`), 26.8 realm drift | Quarkus auto-build, read-only exception, drift filter normalization | [`08-gotchas.md`](08-gotchas.md) | G-056 |
| store.playos.dev deploy: marketplaced write/key errors, volume on root disk, compose env failure, `playos store verify --key` error | 65532 ownership, mount guard, DB env, key file path | `08-gotchas.md` + `playos-marketplace/docs/vps-deploy.md` | G-057 |
| a repo `AGENTS.md` contradicts the code | stale status header | [`AGENTS.md`](AGENTS.md) §7, then fix that repo's file | — |

## When nothing here fits

1. Grep the gotcha index at the top of [`08-gotchas.md`](08-gotchas.md) (rows link into `GOTCHAS/`).
2. Grep the sprint log for the feature: `grep -n "<feature>" 05-sprint-status.md`.
3. Grep the spec: `grep -rn "<term>" playos-spec/src/`.
4. Then **add the row you needed** here — the next agent will ask the same thing.
