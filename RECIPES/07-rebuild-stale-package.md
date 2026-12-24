# 07 — Rebuild one stale package

> **trigger** "I changed it and the image did not", file changes but the device behaves the same ·
> **last-verified** 2026-12-24 (invocation copied from the Makefile's own recipe) ·
> **danger** none (writes `output/<target>`)

**Preconditions** — the target output exists (you ran `make <target>-build` at least once).
Know which package you need: the Buildroot package name, e.g. `playos-shell`, `playos-init`,
`playos-compositor`, `playos-runtime`, `playos-platform-api`, `playos-raylib`,
`playos-raylib-gl43`, `playos-overlay`, `playos-installer`, `playos-samples`, `playos-devd`,
`playos-boot`, `playos-update-fetch`, `linux-firmware`, `linux`.

**Steps**

```sh
cd /home/nikmes/playos/playos-refdistro

# single package, inside the existing target output
make -C buildroot BR2_EXTERNAL="$PWD/br2-external" O="$PWD/output/ally" playos-shell-rebuild

# then re-assemble the image for that target
make ally-dev-usb-image
```

The full `make <target>-build` already runs `-dirclean` on all local PlayOS packages before
building, so plain `make` is *usually* enough. Reach for `-rebuild` when the package caches
something (firmware, kernel) or when you are not rebuilding the whole image.

**Success signal** — prove it in the artifact, not in the log:

```sh
mkdir -p /tmp/img && cd /tmp/img
unsquashfs -d rootfs "$OLDPWD/output/ally/images/rootfs.squashfs" usr/bin/playos-shell
sha256sum rootfs/usr/bin/playos-shell /home/nikmes/playos/playos-shell/build/playos-shell
```

The hashes match, or at least both change after the edit. (`usquashfs -l` listing alone proves
nothing about content.)

**Known failures**

- Dircleaning `playos-lvgl` fails to configure if `playos-shell/external/lvgl` is missing:
  `PLAYOS_LVGL_CONF_OPTS` builds from it, and `playos-overlay`'s OSK links the library. S28
  deleted the tree as part of retiring the LVGL *shell*; it was restored in S48 (`b3a2b0a`) and
  [ADR-0018](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0018-lvgl-overlay-osk.md)
  makes it load-bearing. Do not delete it again while the package exists.
- The package is not in `PLAYOS_LOCAL_PACKAGES` (refdistro `Makefile`), so no target ever
  dircleans it and Buildroot keeps re-installing the old artifact. Symptom: `-rebuild` works but
  the next `make ally-dev-usb-image` silently restores the stale binary. Every package with
  `SITE_METHOD = local` must be listed — `playos-net` was missing and shipped a morning-old build
  through three image builds (S48). Check with
  `grep -h SITE_METHOD br2-external/package/*/*.mk`.


- Rebuilt the wrong output: `output/ally` vs `output/ally-production` vs `output/qemu`. The
  device runs one of them; check which image you actually flashed.
- Kernel-level firmware selections need `linux-firmware-rebuild`, not `-reinstall`.
- After a `-rebuild`, the **packaged** copy under `src/` may still be the old tree: local-site
  packages are `SITE_METHOD = local` and rsync'd at build time — confirm the build log's rsync
  line before assuming a rebuild is enough.
- `output/<target>` from a previous week answers nothing about today's source. Compare timestamps
  before debugging behaviour.

**Evidence** — the hash comparison, in the commit message or sprint doc. "Rebuilt" is not
evidence; "hash changed from X to Y in `rootfs.squashfs`" is.
