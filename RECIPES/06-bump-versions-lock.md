# 06 — Bump `versions.lock` pins

> **trigger** a component commit must reach the image, or `scripts/verify-versions.sh` fails ·
> **last-verified** 2026-12-24 (file format and targets read from the repo) · **danger** none

**Preconditions** — the component commit exists in its repo and is pushed (a fresh clone must be
able to check it out). The consuming change is merged. `scripts/update-versions.sh` **does not
exist** — the helper named in the file header is aspirational; edit by hand.

**Steps**

```sh
cd /home/nikmes/playos/playos-refdistro

git -C ../playos-init rev-parse HEAD          # the commit you are pinning (full SHA)
$EDITOR versions.lock                          # set PLAYOS_INIT_COMMIT=<full sha>  # short note
make verify-pins                               # runs scripts/verify-versions.sh

git add versions.lock
git commit -m "versions.lock: bump init to <short-sha> (<what changed>)"
```

Pin keys: `PLAYOS_{SPEC,INIT,COMPOSITOR,RUNTIME,PLATFORM_API,SHELL,SAMPLES}_COMMIT`,
`BUILDROOT_COMMIT`, `RAYLIB_COMMIT`, `LINUX_VERSION`/`LINUX_SHA256`, plus the version pins
(`WLROOTS_COMMIT`, `MESA_VERSION`, `WAYLAND_VERSION`, `WAYLAND_PROTOCOLS_VERSION`, `LIBDRM_VERSION`,
`LIBINPUT_VERSION`, `LIBXKBCOMMON_VERSION`, `TOOLCHAIN_MUSL_VERSION`, `GCC_VERSION`, and the
`HOST_*` host-build pins). Comment on the line what
the bump contains — that comment is what a future agent reads instead of `git log` archaeology.

**Success signal** — `make verify-pins` exits 0 and prints every pin as set. A subsequent
`make <target>-build` checks out that commit (or, in this workspace, builds the symlinked
working tree — the pin is the contract for fresh clones and CI).

**Known failures**

- Short SHA: the checkout works locally but `make setup` on a fresh clone fails. Always full SHA.
- Pinning an unpushed commit: works here, breaks CI and every other machine.
- `PLAYOS_SPEC_COMMIT` lagging HEAD is normal while spec work has no runtime effect — but
  check it before a release, and note it in `STATUS.md` §Pins if it drifts.

**Evidence** — the commit message in `playos-refdistro`; if the bump unblocks a sprint, one line
in that sprint's doc and `STATUS.md` §Pins.
