# 12 — Run a tag-driven release build

> **trigger** "release a build", "tag a release", "why didn't CI build?" ·
> **last-verified** 2026-12-27 (dev-v0.3.41: first CI dev SDK bundle + S94 devd; Sprint 92/67) ·
> **danger** publishing is outward-facing; tags and releases are public

**Preconditions** — `versions.lock` pins are filled and pushed; host tests are green; you
have push rights to `playos-refdistro`; the release version and notes are agreed.

**Steps**

```sh
cd /home/nikmes/playos/playos-refdistro

# 1. Ordinary image builds are manual-only (no push trigger):
gh workflow run qemu-build.yml --ref main
gh workflow run intel-build.yml --ref main
gh workflow run production-build.yml --ref main

# 2. Production release images are tag-driven:
git tag v0.3.1
git push origin v0.3.1

# 3. Dev images use the dev- prefix. Since Sprint 67, dev-v* tags run only
#    ally-dev + dev-channel and publish the dev-latest OTA bundle without
#    waiting for Intel/prod builds:
git tag dev-v0.3.1
git push origin dev-v0.3.1

# 3b. Full dev artifacts (Ally dev + Intel + Ally prod + checksums) are built
#     by manually dispatching dev-release.yml; the run is a dry run (uploads
#     workflow artifacts, publishes nothing). Production v* releases remain in
#     release.yml.
gh workflow run dev-release.yml --ref main

# 4. Watch the run:
gh run list --workflow release.yml
gh run watch

# 5. Dry run first, whenever the release pipeline itself changed: no tag, nothing
#    published, artifacts kept for 7 days
gh workflow run release.yml --ref main

# 6. Before a tag, exercise the fetch helper on the host and assert the helper,
#    libcurl and the CA bundle are in the built rootfs (S23.3)
bash scripts/qemu-update-check.sh --image output/ally/images/rootfs.squashfs

# 7. Exercise Check -> Download against init in a QEMU guest (S23.4)
make qemu-update-e2e

# 8. Drive the real shell in QEMU with devd virtual input (S23.4-T4)
make qemu-shell-update-e2e
```

`release.yml` builds the production image, signs the EFI binary, emits a **`playosb-3`** bundle
(both payloads, Ed25519 over its header), writes and signs `playos-update.json`, verifies the
result the way a device will (`scripts/playos-update-verify`), and publishes the GitHub Release
with the SDK headers tarball, the standalone SDK bundle and checksums. The manifest and its
`.sig` are what a device actually fetches.

`release.yml` also checks out the pinned `playos-tools` commit (`.playos-tools`, from
`PLAYOS_TOOLS_COMMIT` / `compute-pins`) and builds `playos-sdk-<version>-linux-x86_64.tar.xz`
+ `.sha256` with `scripts/export-sdk-bundle.sh --target ally-production --out
output/release --tools-dir .playos-tools --samples-dir src/playos-samples` before the
`sha256sum *` checksum step. The script sanitizes/relocates the exported toolchain, writes
the root `sdk-manifest.json` + `checksums.sha256`, and verifies the extracted bundle
(doctor/checksums, sdk info, new/validate/build device+desktop, validate-templates.sh,
smoke.sh). The existing `playos-<tag>-sdk-headers.tar.gz` asset is unchanged.

`dev-release.yml` on a `dev-v*` tag also builds a dev-channel update (Intel/prod jobs are
skipped on tags since Sprint 67; full artifacts are dispatch-only): it stamps the Ally dev image with
the tag (minus `dev-`), bundles `rootfs.squashfs` + `bzImage.install`, signs a `dev` manifest,
and publishes the three fixed-name assets to the **`dev-latest`** prerelease with
`gh release upload --clobber`. That fixed tag is what the device's dev-channel default URL
targets (`releases/download/dev-latest/playos-update.json`); it stays a prerelease so GitHub's
`latest` pointer keeps serving production. The publish runs as its own job gated only on
`ally-dev`, so a slow Intel/prod image build cannot hold back the dev channel. Production
devices use `releases/latest/download/playos-update.json`. `ally-dev` also builds the
dev-version SDK bundle and uploads it as the `ally-dev-sdk` workflow artifact; the
`dev-latest` fixed assets are unchanged. This ran successfully for the first time on
`dev-v0.3.41` (2026-12-27, run `52042878174`; `dev-latest` manifest version `0.3.41`, bundle
sha256 `cc9bae26…`, 190,932,849 B; `ally-dev-sdk` 109,686,560 B, `ally-dev-img`
402,075,862 B; includes the S94 `games_deploy` devd).

An empty `CheckForUpdate` URL is resolved by init: the first line of
`/data/config/update-url`, else the channel default. `PLAYOS_CHANNEL` comes from
`board/common/post-build.sh` (`dev` unless the production defconfig overrides it).

The image's `/etc/playos/build-info` is written by `board/common/post-build.sh` for **every**
target and carries `PLAYOS_CHANNEL` (`dev`/`prod`) plus `PLAYOS_VERSION` (the tag, minus a
leading `v`, or `dev` for local builds). Do not add a second writer.

**Success signal** — the tag-triggered workflow is green; the GitHub Release carries the
`.playosb`, SDK headers tarball, standalone `playos-sdk-<version>-linux-x86_64.tar.xz`
(+ `.sha256`) and checksums; the bundle's extraction verification passed inside the script;
`sbverify` accepts the signed EFI binary; the release notes name the tag and the pinned
component SHAs.

**Known failures**

- **A push does not build** — by design. Use `workflow_dispatch` for image builds.
- `verify-versions.sh` fails on an empty or unpushed pin (including `PLAYOS_TOOLS_COMMIT`);
  fill `versions.lock` and push the component commits first ([`06`](06-bump-versions-lock.md)).
- `export-sdk-bundle.sh` fails on a `dev`/empty build-info version without `--version`, a
  missing Mesa build dir or license source, or any remaining host-path/secret scan hit.
- `export-sdk-bundle.sh --target` takes the **output name** (`ally`, `ally-production`), not
  `output/<name>`; `--target output/ally` fails with `buildroot output not found:
  .../output/output/ally` (dev-v0.3.39, fixed in dev-release.yml).
- The SDK bundle verification builds the host desktop raylib shim (`export-sdk.sh`), so CI
  needs the GLFW X11 dev headers (`libxrandr-dev libxinerama-dev libxcursor-dev libxi-dev
  libxext-dev`) and `libcurl4-openssl-dev` (for the native platform-api stub build);
  `scripts/setup-ubuntu.sh` now installs them (dev-v0.3.40 failure).
- Tagging an unpushed commit produces a release nobody can reproduce; push `main` first.
- The prefixes are different: `v*` is production, `dev-v*` is dev.
- Re-running a failed workflow from the Actions tab uses the workflow file on `main`, not the
  tagged commit; fix forward or re-tag deliberately.
- `playos-update-verify` fails with `bundle version … != manifest …` when the tag and the bundle
  disagree. The writer normalises both (no leading `v`); a hand-built bundle may not.
- `etc/ssl/certs/ca-certificates.crt` is generated by the `ca-certificates` finalize hook, so it
  is absent from `target/` until the build reaches target-finalize. A missing bundle mid-build is
  not a packaging bug.
- The QEMU guest E2E cannot reach SSH: the QEMU kernel needs `CONFIG_HW_RANDOM_VIRTIO` and QEMU
  needs `-device virtio-rng-pci`, or `dropbearkey` blocks on `getrandom` during host-key
  generation. The harness supplies both. `dropbear` also refuses a `~/.ssh` not owned by root and
  a blank root password; the harness rewrites the data-disk inode owner/mode and injects an
  `authorized_keys`.
- The shell-driven QEMU mode (`--shell`) renders at ~0.1 fps under TCG. It starts the shell on
  the System column via `/data/config/shell-debug-screen` and holds buttons for 20 s; short taps
  fall between evdev polls. The QEMU kernel needs `CONFIG_INPUT_MISC=y` and
  `CONFIG_INPUT_UINPUT=y` for devd's virtual gamepad.

**Evidence** — record the tag, the workflow run URL, the artifact checksums, and the signed
EFI verification in the sprint/release notes.

## Build-speed caches (Sprint 67)

All image workflows (`dev-release`, `release`, `production-build`, `intel-build`,
`qemu-build`) use Buildroot ccache (`BR2_CCACHE=y`, `~/.buildroot-ccache`, max 1G via
`CCACHE_MAXSIZE`) plus a host-toolchain cache that restores `output/<target>/host` **and**
`output/<target>/build/host-*/.stamp_*` (packed as `cache/host-stamps.tar`). An optional
ally-dev target cache is controlled by repository variable `PLAYOS_CACHE_TARGET=1`, and an
optional self-hosted runner by `PLAYOS_RUNNER` (fallback `ubuntu-24.04`). See
`playos-refdistro/docs/ci-build-cache.md` for keys, budget, security and rollback details.
