# 04 — Build and test quick reference

> **scope** the fastest correct command for each repo; procedures live in `RECIPES/` ·
> **last-verified** 2026-12-24 (test counts from `ctest -N` on the workspace trees; CI triggers from `.github/workflows/`) ·
> **source of truth** the repos' `CMakeLists.txt` and `playos-refdistro/Makefile` ·
> **cost** ~1k tokens

Every C repo is C99 + CMake and builds out of tree in `build/`.

## Host tests

| Repo | Configure + build | Tests (verified 2026-11-12) |
|---|---|---|
| `playos-init` | `cmake -B build -DBUILD_TESTS=ON && cmake --build build` | 12 pass: `init_state`, `boot_media`, `hwmon_names`, `time_sync`, `cmdline`, `boot_slot`, `update_v3`, `version`, `update_policy`, `dev_env`, `profiles`, `security` |
| `playos-runtime` | `cmake -B build && cmake --build build` | 2 pass: `trusted-control`, `profile-client` |
| `playos-platform-api` | `cmake -B build -DPLAYOS_BACKEND=stub && cmake --build build` | 6 pass (stub): `test_power`, `test_gamepad_db`, `test_desktop_shim`, `test_storage`, `test_storage_profile`, `test_storage_env` |
| `playos-compositor` | see below (wlroots 0.20) | 2 pass: `gpu-select`, `perf-stats` (headless/nested are built, not registered) |
| `playos-shell` | `cmake -B build -DBUILD_TESTS=ON && cmake --build build` | 21 pass (needs `libplayos` + trusted IPC + vendored raylib) |
| `playos-samples` | per sample: `cmake -B build && cmake --build build` | none |
| `playos-spec` | `mdbook build` → `book/` | render check |

```sh
cd <repo> && cmake -B build && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure
```

Full procedure, expected output and failure meanings:
[`RECIPES/01-run-host-tests.md`](RECIPES/01-run-host-tests.md).

**Compositor / shell host builds** need wlroots 0.20 from `/opt/playos-deps` (not in Ubuntu
24.04) and, for the shell, `libplayos` + trusted IPC discoverable (shell tests need `-DBUILD_TESTS=ON`):
[`RECIPES/02-build-compositor-host.md`](RECIPES/02-build-compositor-host.md).

## Images

```sh
cd playos-refdistro
make setup                  # clone + pin Buildroot, verify pins
make qemu-build             # ~40 min first time → output/qemu
make qemu-run               # QEMU/OVMF
make qemu-pivot-check       # A/B pivot + forced rollback

make ally-build             # dev rootfs → output/ally
make ally-production-build  # production rootfs → output/ally-production
make ally-dev-usb-image     # dev live+installer USB image (SSH)
make ally-prod-usb-image    # production live+installer USB image

make intel-build            # Intel dev rootfs
make emulator-build         # minimal SDK emulator image
make update-bundle          # dev-signed .playosb
```

`make help` is authoritative; the Makefile lists more aliases than are worth memorising. There
are **no installer build targets** — the live USB is the installer (ADR-0010). Procedures:
[`RECIPES/03-build-qemu-image.md`](RECIPES/03-build-qemu-image.md),
[`RECIPES/04-build-and-flash-ally.md`](RECIPES/04-build-and-flash-ally.md).

CI does not build images on push: `qemu-build.yml`, `intel-build.yml` and
`production-build.yml` are manual (`workflow_dispatch`). Release images are tag-driven
(`v*`, `dev-v*`); see [`RECIPES/12`](RECIPES/12-tag-driven-release.md).

Internals (Stage A Buildroot → B image scripts → C run/flash):
[`10-build-system.md`](10-build-system.md).

## Before you commit

1. Host tests green (or the skip explained).
2. `versions.lock` bumped if the image consumes the change —
   [`RECIPES/06-bump-versions-lock.md`](RECIPES/06-bump-versions-lock.md).
3. `tools/check-map.sh` if this repo changed.
4. One commit per repo, `subsystem: imperative summary`, pushed to `main`.

Hardware acceptance is never implied by a green host build —
[`RECIPES/05-verify-on-ally.md`](RECIPES/05-verify-on-ally.md).
