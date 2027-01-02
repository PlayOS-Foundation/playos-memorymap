# playos-refdistro — the image, and the services that live in it

> **module** `playos-refdistro` · **language** GNU Make + Buildroot configs + C99 (embedded
> services) + shell · **install** the OS image itself · **last-verified** 2027-01-02 ·
> **contract** `playos-spec/src/build-guide.md`, `partition-layout.md`, ADR-0010, ADR-0012 ·
> **cost** ~2.3k tokens

## What it is

The assembly layer: a `br2-external` tree, five defconfigs, kernel and board configs, package
recipes, image/flash/update scripts, `versions.lock` — everything that turns the sibling repos
into a bootable A/B image. It also **contains real source**, not only packaging: the overlay,
installer, recovery UI, Wi-Fi bridge, boot manager, dev companion and update-fetch helper are
built from here.

218 tracked files, ~42.7k lines. Buildroot is pinned to `b13b064` (`2027.02-git`, S84) and the
kernel to 7.4 (S83); Mesa/wlroots/wayland are selected by Buildroot (Mesa 26.3.2, wlroots 0.20.2).

## Boundaries

- **Owns:** target configuration, package set, kernel config, rootfs overlay, disk layout, image
  and flash scripts, update bundles, pins, CI workflows.
- **Must never:** change the installed partition layout without an ADR; ship debug artifacts in a
  production image; pin a branch instead of a full SHA; let a local package ship without
  `-dirclean`.
- **Does not own:** the behaviour of the components it packages — it only decides which commit of
  each goes in.

## Where it sits

```mermaid
graph TD
  SPEC[playos-spec] -.pin.-> LOCK[versions.lock]
  LOCK --> BR[Buildroot b13b064 — 2027.02-git + kernel 7.4]
  INIT[playos-init] --> BR
  RT[playos-runtime] --> BR
  COMP[playos-compositor] --> BR
  SHELL[playos-shell] --> BR
  API[playos-platform-api] --> BR
  SAMP[playos-samples] --> BR
  BR -->|output/target| ROOTFS[rootfs.squashfs]
  subgraph in-repo C programs
    OVL[playos-overlay]
    INS[playos-installer + worker]
    REC[playos-recovery]
    NET[playos-net]
    DEV[playos-devd]
    UF[playos-update-fetch]
    BOOT[playos-boot]
  end
  OVL --> BR
  INS --> BR
  REC --> BR
  NET --> BR
  DEV --> BR
  UF --> BR
  BOOT --> BR
  ROOTFS --> STAGEB[Stage B: gen-*-usb-image.sh]
  STAGEB --> IMG[playos-ally-dev-usb.img]
  ROOTFS --> BUNDLE[.playosb update bundle]
```

## Entry points

- `Makefile:1` — the developer surface; `help` is the default target.
- `scripts/gen-ally-usb-image.sh:59` — Stage B: GPT assembly (ESP 256 MiB, `playos-a` 2048 MiB,
  `playos-data` the rest; **no `playos-b` on live media**).
- `scripts/qemu-boot-check.sh` — boots `-kernel bzImage` with the initramfs embedded (the
  redundant `-initrd` was dropped in S84); production path boots SeaBIOS.
- `scripts/qemu-pivot-check.sh` — synthetic installed disk, slot pivot + forced rollback.
- `src/playos-installer/main.c` — state machine `DISCOVERY → CONFIRM → INSTALLING → SUCCESS/ERROR`
  (raw syscalls + `mkfs`/`blockdev`/`efibootmgr`, no libplayos).
- `src/playos-overlay/main.c` — trusted in-game UI; the compositor maps/unmaps it.
- `src/playos-net/src/main.c` — Wi-Fi bridge; the only talker to `wpa_supplicant`.
- `src/playos-recovery/main.c` — GL-free `wl_shm` recovery UI (`stb_truetype` + evdev).

## Embedded modules — inside this repo, not repos of their own

| Program | Installs | Role | Notes |
|---|---|---|---|
| `src/playos-overlay/` | `/usr/bin/playos-overlay` | pause menu, brightness, power, **OSK rendering** | trusted Wayland client; hidden by default |
| `src/playos-installer/` | `playos-installer`, `playos-install-worker` | destructive phase of install | no-shell fallback; normally driven by the shell (ADR-0010) |
| `src/playos-recovery/` | `playos-recovery` | recovery UI without GL | runs on the pixman compositor; writes its own PNGs |
| `src/playos-net/` | `/usr/bin/playos-net` | Wi-Fi bridge | serves JSON over `/run/playos/net/bridge.sock`, `SO_PEERCRED` gid 1000 (ADR-0012) |
| `src/playos-devd/` | `playos-devd` | dev companion service (ADR-0015) | dev-only; profiles/metrics/suites, loopback + token |
| `src/playos-update-fetch/` | `playos-update-fetch` | HTTP download helper for internet updates (S23.3) | only process with libcurl; init speaks policy over control.sock |
| `src/playos-boot/` | boot manager | frozen PlayOS boot manager / A/B selector (ADR-0016) | host-testable `boot_logic.c` |
| `src/playos-raylib/`, `src/playos-lvgl/` | library packages | pinned raylib 6.0 (+ GL43 variant) + LVGL config | wrappers, not sources |
| `src/playos-bt/` | `/usr/bin/playos-bt` | Bluetooth bridge (S99/ADR-0025) | private trusted D-Bus + BlueZ |
| `src/playos-account/` | `/usr/bin/playos-account` (in `playos-cloud/daemon`) | PlayOSUniverse account daemon (S101/S182) | links playos-cloud accountd |
| `src/playos-cloud/` | symlink to `playos-cloud` | cloud/account daemon sources | package `playos-account` |
| `src/playos-sdl3/` | library package | SDL3 3.4.20 framework runtime (S104) | shared libSDL3.so.0 + closure |

## Key files

| Path | Role |
|---|---|
| `Makefile` | every target; dircleans local packages before each build |
| `versions.lock` | full-SHA pins: Buildroot, kernel, every component, raylib |
| `br2-external/configs/*.defconfig` | qemu, ally, ally-production, intel, emulator |
| `br2-external/package/*/` | one `.mk` + `Config.in` per package (21 PlayOS packages) |
| `br2-external/board/common/rootfs-overlay/` | udev rules, `/etc/group`, dhcpcd, firmware, thermal |
| `br2-external/board/ally/` | `linux.config`, `post-build.sh` (prod lint), `users-table.txt`, `asound.conf` |
| `scripts/` | image assembly, QEMU checks, flash, SDK export, update bundle, host deps, signing |
| `keys/dev/` | dev signing keys — never production trust |

## Interfaces

**Exposes** — `make <target>`; the installed tree (`/init`, `/usr/bin/playos-*`,
`/usr/share/playos/protocols/playos-v1.xml`, rootfs overlay files); artifacts in
`output/<target>/images/` (squashfs, `playos-*-usb.img`, `.playosb`).

**Consumes** — `versions.lock`, `src/<component>` (clones or symlinks), the Buildroot `dl/`
cache, and the kernel cmdline tokens it stages into images (`playos.mode=install`, `playos.live=1`,
`playos.installed=1`, `playos.recovery`, `playos.renderer=pixman`, `playos.autostart=<id>`).

## Build, test, run

```sh
cd playos-refdistro
make setup && make verify-pins
make qemu-build && make qemu-run && make qemu-pivot-check
make ally-build && make ally-dev-usb-image
make ally-production-build && make ally-prod-usb-image
make intel-build / intel-dev-usb-image
make emulator-build && make emulator-run ARGS='--game-dir DIR --game-id ID'
make update-bundle
```

No ctest. Validation is script-based; see [`../RECIPES/03`](../../RECIPES/03-build-qemu-image.md),
[`04`](../../RECIPES/04-build-and-flash-ally.md), [`07`](../../RECIPES/07-rebuild-stale-package.md).

## State and invariants

No global C state (build system + independent embedded programs).

1. Every pin is a full SHA; `make verify-pins` fails on an empty or malformed pin.
2. Local packages are `-dirclean`ed before every build, or edits silently do not ship
   (`Makefile:42-47`).
3. Installed layout is five partitions (ESP, `playos-a`, `playos-b`, `misc`, `playos-data`) and
   must not change without an ADR. **Live media are three** — slot B is created on the target.
4. Production images contain no shell/SSH/debug artifacts; `post-build.sh` fails the build.
5. `playos-game` uid/gid 1001 and groups `audio,render,input` must match
   `playos-init`'s `security.h` (`users-table.txt:14`).
6. Render node `0660 render`; primary DRM node root-only; ASUS EC nodes `0600 root`
   (`99-playos-dri.rules:8`, `99-playos-input.rules:14`).

## Traps and known gaps

- `versions.lock:5` names `scripts/update-versions.sh`, which does not exist — edit pins by hand.
- Kernel **firmware** changes need `linux-firmware-rebuild`, not `-reinstall`.
- Boot is EFI-stub only (`EFI/BOOT/BOOTX64.EFI`), no GRUB (`gen-ally-usb-image.sh:125-126`).
- `keys/dev/` holds real dev private keys (`efi-signing-key.pem`, `manifest-key.sec`).
- The repo's `AGENTS.md` is stale on the package list (there are 21 packages, incl. `playos-net`, `playos-recovery`, `playos-lvgl`, `playos-devd`, `playos-boot`, `playos-update-fetch`, `playos-store-worker`, `playos-device-profile`, `playos-bt`, `playos-account`, `playos-sdl3`, `playos-raylib-gl43`), and describes systemd/OpenRC units that do not exist — `playos-init` is PID 1. Read the `Makefile`, not that header.

## Where to change what

| Want to change | File |
|---|---|
| add/rename a target | `Makefile` |
| pin a component or kernel | `versions.lock` |
| add a package | `br2-external/package/<pkg>/` + `external.mk` + `Config.in` + defconfig |
| rootfs contents/permissions | `br2-external/board/*/rootfs-overlay/` |
| disk image or flash | `scripts/gen-*-usb-image.sh`, `scripts/flash-usb.sh` |
| overlay / installer / recovery / net / devd / update-fetch / boot-manager behaviour | `src/playos-{overlay,installer,recovery,net,devd,update-fetch,boot}/` |

## Read next

[`../10-build-system.md`](../../10-build-system.md) · ADR-0010 (installer consolidation), ADR-0012
(Wi-Fi) in [`../ADRS.md`](../../ADRS.md) · [`../08-gotchas.md`](../../08-gotchas.md) `G-006`, `G-007`,
`G-008`, `G-018`, `G-030`
