# 03 — Build and boot a QEMU image

> **trigger** "build the image", "boot it in QEMU", A/B rollback check ·
> **last-verified** 2026-12-04 (targets read from the Makefile) · **danger** none
> (writes only `playos-refdistro/output/qemu`)

**Preconditions** — `git`, `make`, ~30 GB free disk, and on Ubuntu:
`qemu-system-x86`, `qemu-utils`, `ovmf`, plus the Buildroot host deps
(`playos-refdistro/scripts/setup-ubuntu.sh` installs them). First build is **~40 min**;
later builds reuse `output/qemu` and `dl/`.

**Steps**

```sh
cd /home/nikmes/playos/playos-refdistro

make setup                      # clone + pin Buildroot, check deps
make qemu-build                 # Buildroot → output/qemu
make qemu-run                   # qemu-system-x86_64 + OVMF
make qemu-pivot-check           # A/B slot pivot + forced rollback
```

The build is three stages (Buildroot rootfs → GPT image scripts → run/flash): see
[`../10-build-system.md`](../10-build-system.md). Under the hood `qemu-build` reconfigures the
defconfig, `-dirclean`s every local PlayOS package, then runs the build.

CI does not run on push; to reproduce this in Actions, start `qemu-build.yml` manually
([`12-tag-driven-release.md`](12-tag-driven-release.md)).

**Success signal**

- `output/qemu/images/` contains the EFI/disk artifacts; the build ends with Buildroot's
  `>>>   Executing post-image script` line and no `Error 2`.
- `make qemu-run` reaches the shell (the serial log shows the compositor `entering main loop`
  and shell start), with no kernel oops.
- `qemu-pivot-check` prints a pass for both the pivot and the forced rollback.

**Known failures**

- **Stale image:** `output/qemu` from an older tree answers nothing about your change. If
  behaviour contradicts the source, delete `output/qemu/images` and rebuild before debugging.
- The **emulator** image (`make emulator-build`) needs a `playos-data` disk attached, otherwise
  it takes the live/install early-out and never starts the session.
- OVMF not found → install `ovmf`; the boot script expects `OVMF_CODE`/`OVMF_VARS` under
  `/usr/share/OVMF`.
- Kernel firmware changes need `<pkg>-rebuild`, not `-reinstall`.
- **Black screendump although the shell booted:** default stdvga `Virtual-1` can fail
  `Atomic commit failed: Out of memory`. Capture with
  `-vga none -device virtio-gpu-pci` (G-037).

**Evidence** — QEMU results go in the sprint doc as *QEMU evidence*, never as device
acceptance. Say which image directory and commit produced it.
