# 12 — Run a tag-driven release build

> **trigger** "release a build", "tag a release", "why didn't CI build?" ·
> **last-verified** 2026-12-04 (workflow triggers read from `.github/workflows/`) ·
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

# 3. Dev images use the dev- prefix:
git tag dev-v0.3.1
git push origin dev-v0.3.1

# 4. Watch the run:
gh run list --workflow release.yml
gh run watch
```

`release.yml` builds the production image, signs the EFI binary, emits the `.playosb` and SDK
tarball with checksums, and publishes the GitHub Release. `dev-release.yml` builds the Ally
and Intel dev images and publishes them.

**Success signal** — the tag-triggered workflow is green; the GitHub Release carries the
`.playosb`, SDK tarball and checksums; `sbverify` accepts the signed EFI binary; the release
notes name the tag and the pinned component SHAs.

**Known failures**

- **A push does not build** — by design. Use `workflow_dispatch` for image builds.
- `verify-versions.sh` fails on an empty or unpushed pin; fill `versions.lock` and push the
  component commits first ([`06`](06-bump-versions-lock.md)).
- Tagging an unpushed commit produces a release nobody can reproduce; push `main` first.
- The prefixes are different: `v*` is production, `dev-v*` is dev.
- Re-running a failed workflow from the Actions tab uses the workflow file on `main`, not the
  tagged commit; fix forward or re-tag deliberately.

**Evidence** — record the tag, the workflow run URL, the artifact checksums, and the signed
EFI verification in the sprint/release notes.
