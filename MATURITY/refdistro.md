# refdistro — maturity review (image, packages, overlay/installer/recovery/net)

> **scope** maturity and completeness review of `playos-refdistro` (Buildroot `br2-external`
> tree, defconfigs, packages, disk images, update bundles, embedded overlay/installer/recovery/
> net/devd/bt/account/cloud programs) · **last-verified** 2027-01-02 · **source of truth**
> [`MODULES/refdistro/`](../MODULES/refdistro/index.md) pages,
> [`CODE-REVIEW.md`](../CODE-REVIEW.md), `STATUS.md` parked checks, spot-checks of
> `playos-refdistro/` · **cost** ~1.2k tokens

**Verdict: most mature code module (grade B), documentation lags code.** The assembly pipeline,
installer engine split, recovery, boot logic and net bridge are strong and tested. A **Critical
installer disk-selection bug** and a **High Wi-Fi escaping bug** remain open, and the module
pages materially understate the post-December code.

## Shipped / evidence

- Full image pipeline: `br2-external`, five defconfigs, `versions.lock` (full SHA +
  `make verify-pins`), Stage B GPT/USB assembly, `.playosb` update bundles, recovery/installer
  media scripts. Kernel 7.4 (S83), Buildroot `b13b064`, Mesa 26.3.2, wlroots 0.20.2 (S84).
- Embedded C: overlay (+ OSK), installer engine/worker/raylib UI with bounded child-diagnostic
  capture (`run_cmd`), GL-free recovery, `playos-net`, `playos-devd`, `playos-update-fetch`,
  `playos-boot` (`boot_logic.c`), plus lvgl/raylib wrappers; host tests for `playos-boot`,
  `playos-net` (`test_profiles`), `playos-devd`.
- Installer has a correct sysfs parent-disk resolver `disk_name_of` (`installer/format.c:127`).

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| RD-01 | **Critical** | open, confirmed | Three hand-rolled strip-trailing-digit parent-disk derivations in `installer/main.c:359,408,941` while the correct `disk_name_of` (`format.c:127`) is unused — `nvme0n1`/`sda10` can mis-resolve and format the wrong disk. |
| RD-02 | High | open, confirmed | SSID bytes spliced raw into JSON and `SET_NETWORK "…"` without escaping (`playos-net/src/main.c:355,387,403,436`, `wpa_bridge.c:352,362`); `net_json_str` is a parser, not an escaper — a rogue AP's quote/backslash corrupts frames. |
| RD-03 | Medium | open, confirmed | `playos-net` builds without `-Wall -Wextra` (`src/playos-net/CMakeLists.txt`; only `test_profiles` sets them) — untrusted Wi-Fi parser compiles silent. |
| RD-04 | Medium | open | `is_gamepad_device`/`find_gamepad`/read helpers duplicated installer↔overlay and already diverging (CODE-REVIEW C2). |
| RD-05/06/07 | Low | open | File-scope globals; per-glyph-per-frame `stbtt_GetCodepointBitmap` malloc in recovery (`recovery/main.c:210`); hardcoded pixel arithmetic in overlay. |
| RD-08 | Medium | open | New programs `playos-bt` (S99), `playos-account` (S101), `playos-cloud` (S114), `playos-sdl3` (S128/S129) are not covered by the issues register / module audit. |

## Completeness

- Code pipeline matches the contract; no missing build target. A/B payload is **rootfs-only**
  (internal install keeps the old kernel) — open follow-up recorded in `STATUS.md`.
- Installer partitioning has no host test (needs root/block device); no top-level `ctest`.
- Module pages understate scope: **21** PlayOS packages in `br2-external/package/` (page says
  16); embedded-program table omits `playos-bt`/`playos-account`/`playos-cloud`/`playos-sdl3`/
  `playos-store-worker`/`playos-device-profile`/`playos-raylib-gl43`.

## Stale claims to refresh in [MODULES/refdistro/](../MODULES/refdistro/index.md)

- Package count 16 → 21; embedded program list and `last-verified` 2026-12-24 outdated.
- `versions.lock` header still names the nonexistent `scripts/update-versions.sh`; repo
  `AGENTS.md` package/unit claims stale (RD-08).
- No mention of S99/S101/S114/S125/S140 changes in the module pages.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **installer: disk-selection correctness** — replace the three strip-digit derivations with
  `disk_name_of`, host fixtures for `nvme0n1`/`sda10`, dedupe shared helpers.
- **net: untrusted-input hardening** — one JSON/`SET_NETWORK` escaper for every SSID byte,
  enable `-Wall -Wextra` on `playos-net`, tests for quotes/backslashes/UTF-8.
- **refdistro: module audit refresh** — review and document `playos-bt`/`playos-account`/
  `playos-cloud`/`playos-sdl3`/store-worker/device-profile, update package counts and tables.
- **installer/recovery test seams** — host tests for the install step machine and recovery
  render/alloc paths where root is not required.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
