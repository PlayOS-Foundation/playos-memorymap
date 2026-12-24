# 10 — Build system: how images are produced

> **scope** Stage A/B/C internals of the image build ·
> **last-verified** 2026-12-24 (targets, defconfigs, packages and partition layout re-read from the Makefile and `scripts/`; CI triggers from `.github/workflows/`) ·
> **source of truth** `playos-refdistro/Makefile` + `scripts/` + `br2-external/`; `make help` wins ·
> **cost** ~2k tokens
>
> Procedures are in `RECIPES/03` (QEMU) and `RECIPES/04` (Ally). Read this when a build
> *misbehaves*, not when you just need the command.

## 1. The three stages

```
Stage A  Buildroot builds a target rootfs (kernel, packages, squashfs/initramfs, ext2)
Stage B  bash + sgdisk/sfdisk + losetup + mkfs + mount assemble GPT disk images
Stage C  run/verify/flash: QEMU boot, A/B pivot check, dd to USB
```

- **Stage A** is Buildroot: one output directory (`O=`) per target, selected by a defconfig.
- **Stage B** is not genimage — plain `bash` and partition tools.
- **Stage C** boots the result (QEMU) or writes it to a device (`dd`).

Everything is pinned by `versions.lock`.

## 2. Entry points

```sh
make setup              clone + pin Buildroot, clone/skip components, verify pins
make verify-pins        fail on a missing or inconsistent pin

make qemu-build         → output/qemu           make qemu-run / qemu-pivot-check
make ally-build         → output/ally           (dev rootfs)
make ally-production-build → output/ally-production
make ally-dev-usb-image / ally-prod-usb-image   live+installer USB images
make ally-dev-flash  / ally-prod-flash          flash (prompts; needs root)
make intel-build / intel-dev-usb-image / intel-dev-flash
make emulator-build / emulator-run              SDK emulator image
make update-bundle      dev-signed .playosb from the Ally squashfs
make clean / distclean
```

Aliases exist (`ally-usb-image`, `ally-flash`, `intel-usb-image`, `intel-flash`) for older
notes; prefer the `-dev-`/`-prod-` pair.

Every `*-build` target runs **three** Buildroot invocations: the `<defconfig>`, a
`-dirclean` of all local `playos-*` packages, then the full build. The dirclean is why source
edits are picked up — local-site packages are rsync'd into `output/<target>/build/` only once.
Calling `make -C buildroot` directly skips it (use
[`RECIPES/07`](RECIPES/07-rebuild-stale-package.md) for a single package).

## 3. The five defconfigs

| Defconfig | Output | Purpose |
|---|---|---|
| `playos_qemu_x86_64_defconfig` | `output/qemu` | dev target: generic x86_64, softpipe GL, embedded initramfs kernel (no `-initrd` since S84), optional GRUB EFI disk |
| `playos_ally_defconfig` | `output/ally` | Ally **dev**: amdgpu, BusyBox + Dropbear + evtest, embedded initramfs |
| `playos_ally_production_defconfig` | `output/ally-production` | Ally **production**: no BusyBox/Dropbear/evtest, post-build script fails the build on debug artifacts |
| `playos_intel_pc_defconfig` | `output/intel` | Intel PC: i915 + Mesa iris, HDA |
| `playos_emulator_defconfig` | `output/emulator` | minimal SDK session; a device game arrives on the `playos-data` disk and init launches it with `playos.autostart=<game-id>` |

There is **no installer defconfig and no installer image target** (ADR-0010): the live USB is
the installer, and the install UI is a shell app (S14.5).

Key knobs: `BR2_LINUX_KERNEL_CUSTOM_CONFIG_FILE` → `board/<target>/linux.config` (kernel
**7.4**, S83); `BR2_LINUX_KERNEL_INITRAMFS_SOURCE=$(BINARIES_DIR)/rootfs.cpio` on Ally (embedded in
the bzImage, so the EFI stub needs no external initrd); `BR2_ROOTFS_OVERLAY` =
`board/common/rootfs-overlay` (+ `board/dev/` on dev images only);
`BR2_ROOTFS_USERS_TABLES` → `board/ally/users-table.txt` (creates `playos-game` 1001).

## 4. br2-external structure

```
br2-external/
├── external.desc / external.mk / Config.in
├── configs/                  the five defconfigs
├── board/
│   ├── common/               busybox.config, shared rootfs-overlay/
│   ├── dev/                  dev-only overlay (playos-ssh-bringup)
│   ├── ally/                 linux.config, users-table.txt, post-build.sh
│   ├── intel/                linux.config
│   ├── qemu-x86_64/          linux.config, grub.cfg
│   ├── qemu-installer/       linux.config (legacy; no image target consumes it)
│   └── patches/
└── package/                  one dir per package: Config.in + <pkg>.mk
```

Sixteen PlayOS package recipes: `playos-boot`, `playos-compositor`, `playos-devd`,
`playos-init`, `playos-installer`, `playos-lvgl`, `playos-net`, `playos-overlay`,
`playos-platform-api`, `playos-raylib`, `playos-raylib-gl43`, `playos-recovery`,
`playos-runtime`, `playos-samples`, `playos-shell`, `playos-update-fetch`. Fifteen are in
`PLAYOS_LOCAL_PACKAGES` (all but `playos-update-fetch`, which uses the same local-site recipe).

Each is a `SITE_METHOD = local` cmake package: `SITE` points at `../src/<pkg>` (a symlink into
this workspace, or a clone), and `playos-init.mk` installs the binary as `/init` through a
post-install hook.

## 5. Stage B — disk images

**Live USB** (`scripts/gen-ally-usb-image.sh`, dev and prod flavors) — 3 partitions:

```
1: ESP         256 MiB  FAT32   EFI/BOOT/BOOTX64.EFI  (bzImage + embedded initramfs)
2: playos-a   2048 MiB  ext2    system A = install payload (rootfs.squashfs, BOOTX64.EFI)
3: playos-data  rest    ext4    writable data; optionally seeded with a dev SSH key
```

No `playos-b` on live media — slot B is created on the **target** disk at install time (the
installed layout is five partitions: ESP, `playos-a`, `playos-b`, `misc`, `playos-data`).
`sgdisk` is used when available, `sfdisk` otherwise (same layout, different syntax).

**QEMU** does not use the disk scripts: `qemu-boot-check.sh` boots `-kernel bzImage` under
OVMF with the initramfs **embedded** (the redundant `-initrd` was dropped in S84; the
production path boots SeaBIOS without OVMF) and a 256 MiB `data.img` (ext4, label
`playos-data`), captures the serial console and asserts the boot-stage marker.
`qemu-pivot-check.sh` builds a synthetic installed disk and verifies slot pivot **and** the
forced rollback (`boot_count >= 3 && health != good`, read back from `boot.json`).

## 6. Stage C — flash and update artifacts

- `scripts/flash-usb.sh <image>` lists removable devices, requires typing `YES`, then `dd`s.
- `scripts/create-update-bundle.sh <rootfs.squashfs> <version> <out.playosb>`:

```
[4B "PBS1"][4B header_len LE][JSON header][raw squashfs][4B sig_len LE][hex HMAC-SHA256]
```

The HMAC key is a hardcoded **development** key; `playos-init` verifies before writing.

## 7. Host dependencies (native builds only)

`scripts/build-host-deps.sh` builds a pinned Wayland/wlroots 0.20 stack into `/opt/playos-deps`
(Ubuntu 24.04 is too old): `source /opt/playos-deps/env.sh`. Affects only native
compositor/shell builds — the image gets its stack from the pinned Buildroot commit.
`scripts/setup-ubuntu.sh` installs the distro packages Buildroot needs.

## 8. Where artifacts land

```
output/<target>/
├── build/    per-package build dirs (linux-*, playos-*, …)
├── host/     host tools
├── target/   assembled rootfs
└── images/   bzImage, rootfs.cpio, rootfs.ext2, rootfs.squashfs, rootfs.tar,
               playos-*-usb.img (Stage B), data.img / installed.img (QEMU)
```

The device runs whichever image you actually flashed — `output/ally` vs `output/ally-production`
vs `output/qemu` are different builds.

## 9. Build-system traps

- `sudo` is required for the image scripts (`losetup`, `mount`, `mkfs`).
- Images are sparse: a 3.5 GiB `.img` occupies a few hundred MiB until written.
- Kernel **firmware** selections need `linux-firmware-rebuild`, not `-reinstall`.
- `make clean` preserves `dl/`; `distclean` removes it and the Buildroot clone.
- First build ~40 min (toolchain); per-output dirs do not share objects, so
  `ally-production-build` starts colder than you expect.
- Pins are edited by hand — the `scripts/update-versions.sh` named in the file header does not
  exist ([`RECIPES/06`](RECIPES/06-bump-versions-lock.md)).
- A stale `output/<target>` answers nothing about today's source; compare timestamps before
  debugging behaviour.

## 10. CI and image builds

GitHub Actions do **not** build the OS on every push. The three image workflows are
manual-only (`workflow_dispatch`):

| Workflow | Covers |
|---|---|
| `qemu-build.yml` | QEMU build + boot check |
| `intel-build.yml` | Intel cross-build |
| `production-build.yml` | production Ally image + debug-free assertions |

Release artifacts are tag-driven:

| Workflow | Trigger |
|---|---|
| `release.yml` | tags `v*` |
| `dev-release.yml` | tags `dev-v*` (also manual dispatch) |

Start an image build from **Actions → workflow → Run workflow**, or
`gh workflow run qemu-build.yml`. Local `make` targets are unchanged. Procedure:
[`RECIPES/12`](RECIPES/12-tag-driven-release.md).

## 11. Reproduce an image from scratch

```sh
cd playos-refdistro
make setup
make qemu-build && make qemu-run
make ally-build && make ally-dev-usb-image
make ally-production-build && make ally-prod-usb-image
make update-bundle
```
