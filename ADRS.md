# ADRs — what is already decided

> **scope** index of the 24 architecture decisions ·
> **last-verified** 2026-12-25 · **source of truth** `playos-spec/src/adr/` ·
> **cost** ~1k tokens

Read the ADR before proposing a change that contradicts it; re-opening a decision needs a new
superseding ADR, not a commit. The "constrains you" column is the part that saves a wasted day.

| ADR | Decision | Constrains you |
|---|---|---|
| [0001](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0001-repository-structure.md) | Six repositories with strict ownership and dependency direction | Do not move code between repos or add a shared library to "avoid duplication" |
| [0002](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0002-ipc-transport.md) | Unix sockets, length-prefixed frame + JSON body | No D-Bus, Varlink, gRPC, or netlink. `playos-init/ipc/ipc.h` is canonical |
| [0003](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0003-libc-choice.md) | musl libc only | No glibc, no NSS, no `getgrnam` in PID 1; everything must build against musl |
| [0004](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0004-compositor-framework.md) | wlroots as the foundation, console policy in PlayOS | Do not port to another compositor framework; pin tracks wlroots 0.20 |
| [0005](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0005-update-engine.md) | **Minimal custom updater**, not RAUC (title is legacy — read the Decision) | The static musl PID 1 cannot carry OpenSSL/PKCS#11; `.playosb` format is fixed |
| [0006](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0006-ui-framework.md) | Raylib for shell, overlay and games (custom `rcore_playos` backend) | Do not introduce SDL/Qt/GTK; LVGL is a widget layer *inside* a raylib texture |
| [0007](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0007-audio-stack.md) | Direct ALSA, single exclusive PCM | No PipeWire/PulseAudio; anything that wants audio must take the foreground handoff |
| [0008](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0008-gpu-discovery.md) | Enumerate DRM devices by PCI identity and connector | **Never hardcode `/dev/dri/card0`**; use `gpu_discovery.c` |
| [0009](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0009-gamepad-mapping-database.md) | Embed SDL GameControllerDB in `playos-platform-api` | Do not special-case a pad in the shell; add a mapping entry instead |
| [0010](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0010-live-usb-installer-consolidation.md) | The live USB **is** the installer (runtime handoff) | No separate installer image; `playos-installer` is only the no-shell fallback |
| [0011](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0011-recovery-ui.md) | Recovery is a shell mode (`SCREEN_RECOVERY`, `PLAYOS_RECOVERY=1`) | Recovery must stay GL-free and run on the software compositor |
| [0012](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0012-wifi-stack.md) | `wpa_supplicant` + `dhcpcd` + `playos-net` bridge, no D-Bus | Network work goes through `control.sock`; do not add a network daemon with its own bus |
| [0013](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0013-input-delivery.md) | Input is evdev/seat-level; overlay surface is a stub | Touch/text does not travel as `wl_touch`/`zwp_text_input_v3` — check this before writing a client |
| [0014](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0014-shell-ui-media-bar.md) | Raylib cross-media-bar shell; LVGL shell withdrawn | No LVGL in the shell; overlay OSK only. Third-party icons need a permissive licence + notice (Lucide ISC) |
| [0015](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0015-dev-companion.md) | Dev-only companion channel, typed ops, loopback + token | No dev verbs on `control.sock`; no generic exec; production must not ship the service, marker or CLI |
| [0016](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0016-boot-chain-ab.md) | Boot-chain A/B via a frozen PlayOS boot manager, selector + attempt counter | Never overwrite an installed manager over the network; selector and rootfs move together; QEMU proves rollback first |
| [0017](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0017-system-time.md) | System time: kernel RTC, unauthenticated SNTP, one status contract | Clock authors stay in init; games read one status file/API, no ad-hoc NTP |
| [0018](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0018-lvgl-overlay-osk.md) | LVGL stays for the overlay on-screen keyboard | No LVGL in the shell; overlay OSK only |
| [0019](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0019-time-zone-tzdata.md) | Time zones by IANA name, backed by tzdata | No fixed offsets; use named zones and tzdata |
| [0020](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0020-renderer-agnostic-sdk.md) | Renderer-agnostic SDK and multi-API graphics stacks (GL 4.6/GLES 3.2/Vulkan 1.3; raylib optional framework) | Do not add rendering to `libplayos`; renderers follow `game-window-contract.md`; raylib stays optional with ES3/GL43 variants |
| [0021](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0021-shell-vector-rendering.md) | Shell vector rendering: analytic SDF primitives + CPU-prerasterized cached SVG assets; a general GPU vector-path renderer is deferred | Do not add NanoVG/nanovgXC or a stencil/EGL vector layer without meeting the adoption gate; keep SDF + cached SVG as the production path |
| [0022](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0022-shell-vector-renderer-evaluation.md) | NanoVG / nanovgXC evaluation: **NO-GO now**, deferred with an adoption trigger | Re-opening the vector renderer requires a concrete path-rendering need and a superseding ADR; the S77 measurements are the baseline |
| [0023](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0023-shared-durable-store.md) | Shared durable store (`libplayos-store`) for global and per-profile persistence: CRC32 envelope, atomic generations, quarantine/recovery, lock | New small JSON stores go through `libplayos-store`; do not add another ad-hoc atomic-write copy |
| [0024](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0024-sdl3-framework.md) | SDL3 3.4 as a shared framework (images + SDK `frameworks/sdl3`) with a reusable `playos_sdl` bridge; SDL2/Vulkan off in Phase 1 | SDL ports link the image SDL3/dep stack via the SDK framework and the bridge; SDL video/audio drivers limited to Wayland/EGL/GL(ES)/ALSA; no allowlist changes, no per-game static SDL copies |

## Open questions the ADRs do not settle

- Production key management (HSM, dm-verity/IMA) — post-MVP, ceremony unspecified.
- A seccomp **allowlist** for games — deliberately deferred (ADR-0002-adjacent risk trade-off,
  see `07-security.md`).
- Installer boot-path alignment: the A/B payload carries rootfs only, so an internal install
  keeps the old kernel (open follow-up, `STATUS.md`).
