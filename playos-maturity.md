# PlayOS maturity review & proposed sprints

> **scope** review of the PlayOS OS itself (boot/update/installer, QA automation, diagnostics,
> storage/data, security/release ops, device polish, store/library UX) and the proposed maturity
> sprints S159+ that close the gaps · **last-verified** 2027-01-02 ·
> **source of truth** `playos-spec/src/sprints/roadmap.md`, `STATUS.md` §Parked checks /
> §Open follow-ups, repo code · **cost** ~4.1k tokens

> **Maturity index:** [`MATURITY/README.md`](MATURITY/README.md) — OS review (this page), shell full review ([`MODULES/shell/maturity.md`](MODULES/shell/maturity.md)) and lightweight per-module reviews written 2027-01-02 (init, compositor, platform-api, runtime, refdistro, samples, tools, sdk, device-profiles, sdl3-porting).
>
> **Status: specified 2027-01-02 in `playos-spec` (implementation not started; all S159–S170
> sprint docs are implementation-ready).** The short phase roadmap is [`playos-roadmap.md`](playos-roadmap.md).
> The operator/legal-gated queue in `playos-spec/src/sprints/roadmap.md` (S151–S153, S155–S157,
> optional S131/S65→S66) is separate; this review covers OS maturity/polish around it. S162
> requires S131 first.

## Where the OS stands (2027-01-02)

The platform core is strong: boot straight into a controller-first library, local profiles,
sandboxed games (Landlock + seccomp + `NO_NEW_PRIVS`), A/B updates with 3-strike rollback,
DRM/KMS compositor, overlay OSK, shell screens (Home/Library/Store/Settings/System/Account/
Trophies/Media/Gallery/Developer/Recovery/Installer), PlayOS Store client + worker, SDK/agent
surface and a live web/cloud stack. The last stretch of work focused on web/cloud/marketplace,
SDK and licensing, so the remaining OS-level gaps are mostly reliability, verification and
device-polish items — documented as parked checks and open follow-ups rather than missing
architecture.

### Evidence (from the tree, 2027-01-02)

- **Boot / update:** internal install currently runs the old kernel (the A/B payload is
  rootfs-only — open follow-up); live-path boot is 5.63 s vs the <5 s target (installed path
  3.28 s); S83/S84 live-USB flash + on-device 3-strike rollback re-checks are parked (QEMU
  covers pivot/rollback); post-update Wi-Fi association needed one manual reconnect in one
  S84 observation.
- **Installer / recovery:** `wipefs`-on-reinstall symptom was never re-tested after the
  mount-release change; standalone installer rerun and forced mid-install failure card are
  parked; F3 no-DRM fallback still needs a console text UI; installer/recovery input matrix
  (touch/controller/OSK) parked.
- **QA / CI:** host tests run per repository with no root/aggregate workflow; image builds
  are manual-only; QEMU TCG/softpipe is too slow for FPS thresholds; the Ally has no
  `/dev/uinput`, so controller/touch UI matrices (S28/29/35/60, S119 touch, S75 active frame
  timing) are parked human checks; perf baselines/HUD (S65/S66) optional.
- **Diagnostics / support:** S131 crash diagnostics/support bundles is implementation-ready
  and unshipped (optional in title; pulled forward as the prerequisite of S162); logs are append-only across restarts (`/data/log/*.log`) with no
  rotation/retention; `playos-ctl` is specified but unimplemented (testing gap P7),
  `uname -n` reports `(none)` (P5), dev-image diagnostic tools missing (P6); DRM panic
  screen photo/scanout proof parked.
- **Device polish:** shell localization landed in P4-S5 (locale registry, French, Language
  row; en/de + OS-wide locale/format/keyboard work stays S166), alongside reduce-motion and
  text-scale; high-contrast/OLED human sign-off (S60), S144 screen-reader pass, S32 tone/motion
  feel, S36 palette checks are parked; S125 AC/DC unplug battery behavior parked; S124 physical
  haptics/rumble checks parked.
- **Hardware features with code and remaining evidence:** S140 microSD is closed 2027-01-02
  (Ally evidence recorded incl. ext4; all filesystem variants verified); S99 real Bluetooth
  gamepad pairing E2E parked; S96 fan/thermal/TDP human effects unmeasured; S98
  panel-overdrive handling; S83/S84 live-USB flash/on-device 3-strike rollback re-checks
  remain optional hardware evidence.
- **Security / release operations:** manifest signatures are warn-only today; production
  Secure Boot/key ceremony and production signing keys remain post-MVP; offsite restic
  destination, real SMTP, TOTP enrollment and some operator checks open; production images
  not rebuilt/linted since S62/S63/S115/S116 follow-ups; no SBOM/dependency-scanning gate.
- **Data lifecycle:** no user-facing storage-management/cleanup flow; uninstall leftovers and
  factory-reset/profile-deletion scopes not systematically covered; save export/backup and
  cloud-save conflict UX are thin; low-storage warnings absent.
- **Experience details:** download queue is basic (no pause/resume/retry/ETA); library
  search/filter with OSK typing parked (S35); no screenshot recording/share; Store
  offline/error recovery and update changelog/notifications in the shell are minimal.

## Completeness snapshot (2027-01-02)

**What is complete (verified via module pages + 2027-01-02 spot-checks):** every code module
implements its contract — boot/A/B/updates/installer/recovery, sandboxed launch + IPC, DRM/KMS
Wayland session, `libplayos` 0.13.0 public ABI, trusted/verify/store libraries, Buildroot image
pipeline + embedded services, SDK/CLI/packaging/publishing, reference samples, device-profile
contract, SDL3 framework/bridge. The remaining OS-level gaps are reliability evidence, hardening,
and documentation freshness — captured as parked checks and the module reviews, not as missing
architecture.

**Cross-module maturity findings (highest leverage, from the 2027-01-02 module reviews):**

- **Correctness / safety (open):** installer parent-disk derivation can mis-resolve
  `nvme0n1`/`sda10` (`refdistro` RD-01, **Critical**); PID-1 still accepts unvalidated
  `game_id` in the device launch path (`init` INIT-01, High) and lacks SIGTERM→SIGKILL
  escalation; `playos-net` splices raw SSIDs into JSON/`SET_NETWORK` (`refdistro` RD-02, High);
  `shell_poll_json` leaks per poll and installer error replies are treated as success
  (`runtime` RT-01/RT-02, High); touch prototypes sit outside `extern "C"` and atomic write
  lacks `fsync` (`platform-api` API-01/API-02, High); reference sample backgrounding skips
  `EndDrawing` (`samples` SAMP-01, High).
- **Security / trust:** `playos_manager_v1` bind lacks the `SO_PEERCRED` check its docblock
  claims (`compositor` COMP-02/G-036); untrusted-string JSON/path handling in runtime/net
  (`CODE-REVIEW` C3, C4).
- **Build / verification gates:** no warning flags in `platform-api`, `playos-net`, most
  samples (C1); SDK build scripts do not fail on non-musl binaries (`tools` TOOLS-01);
  compositor state machine and headless/nested tests are not run in CI (`compositor` COMP-03);
  samples have no behavioural lifecycle test; `sync-playos-protocol.sh --check` and
  `check-large-deletions.sh` are not wired into CI.
- **SDK build gates / evidence:** SDK build scripts do not fail on a non-musl binary and
  `build-device.sh` only warns on a missing `bin/game` (`MATURITY/sdk.md` SDK-01); PR CI
  (`sdk-verify.yml`) validates CLI/docs/manifests without an exported SDK — exported-SDK
  `smoke.sh`/template builds run only in release/dev-release workflows (SDK-02); Rust/Zig FFI
  starters are parked by `check-ffi-starters.sh` (SDK-03); agent surface and asset/acceptance
  lack a recorded on-device pass; the local host suite ran 224 tests with 1 failure
  (real-session acceptance expects 1280×720 while the compositor nested output floors at
  1920×1080, `cee1811` — SDK-09); S131 unshipped but pulled forward as S162's prerequisite.
  SDK module pages were refreshed 2027-01-02; minor doc drift remains in `playos-tools`
  (SDK-06).
- **Coverage / evidence:** only one device profile hardware-validated (`device-profiles`);
  SDL3 path has one port and parked audio/controller/soak checks.
- **Documentation freshness:** module pages for init/runtime/platform-api/compositor/refdistro/
  samples/tools/sdk/device-profiles/sdl3-porting were refreshed 2027-01-02 (counts, versions,
  sample/package lists, citations, `last-verified`). Remaining outside this map: `docs/sdk.md`
  verification date, `playos-tools/AGENTS.md` MCP tool count, `playos-refdistro/AGENTS.md`.
  `MODULES/shell` is owned by the parallel shell track.

See [`MATURITY/README.md`](MATURITY/README.md) for the per-module reviews and evidences.

## Proposed maturity / polish sprints (S159+)

### Wave 1 — reliability & verification foundations (do first)

| Sprint | Title | Scope / why |
|---|---|---|
| **S159** | **Boot, Update & Rollback Integrity** | Make the A/B payload complete (kernel/boot where applicable — internal install currently keeps the old kernel), re-verify 3-strike rollback + boot-manager fallback in QEMU and on the Ally, add boot-time budget checks (live 5.63 s → <5 s; keep installed 3.28 s), fix/soak post-update Wi-Fi reconnect, retest installer `wipefs`/reinstall and power-cut updates. Repos: `playos-init`, `playos-refdistro`, `playos-spec`. |
| **S160** | **Installer & Recovery UX Maturity** | No-DRM/F3 console fallback, standalone installer rerun + mid-install failure card, reinstall/wipefs flow, recovery actions (rollback/reflash/backup), installer/recovery touch + controller + OSK usability, destructive-action holds, accurate progress/error messaging. |
| **S161** | **Device QA, CI & Validation Automation** | Aggregate/root host-test workflow; uinput/evdev injection in QEMU/devd so controller/touch/keyboard UI matrices and shell frame timings become automated (retires many parked checks); nightly QEMU boot/pivot/update/recovery smoke; on-device Ally smoke via device-farm; shell visual/perf baselines; soak suite. |
| **S162** | **Diagnostics, Logging & Support Maturity** | Promote S131 crash/support bundles to shipping: structured boot/crash markers + log rotation/retention + redaction, on-device “Report problem”/export bundle flow, health/doctor summary, complete `playos-ctl` (P7), hostname identity (P5), dev-image diagnostics tools (P6), DRM panic verification. |

### Wave 2 — security, data & storage

| Sprint | Title | Scope / why |
|---|---|---|
| **S163** | **Security & Release Operations Maturity** | Production Secure Boot/key ceremony execution plan, production signing-key separation/rotation, manifest signature enforcement rollout (currently warn-only), SBOM/dependency/vuln scanning, backup/restore + offsite restic automation, operator-gated check closure (TOTP/SMTP/backups), release-channel runbook verification. |
| **S164** | **Storage & Data Lifecycle** | User-facing storage usage/cleanup (games, cache, screenshots, downloads, updates), uninstall leftover cleanup, removable-storage flows (S140 microSD closed 2027-01-02 with Ally evidence incl. ext4), save export/backup/restore, cloud-save conflict UX, factory-reset and profile-deletion scopes, low-storage warnings. |

### Wave 3 — device experience polish

| Sprint | Title | Scope / why |
|---|---|---|
| **S165** | **Power, Thermal, Display & Audio Maturity** | S125 AC/DC unplug + ON_BATTERY behavior, TDP/EPP/fan/thermal human measurements, suspend/resume soak, battery health + charge-limit status, refresh-rate/VRR/HDR settings, panel brightness/overdrive handling, audio gaps (shell sounds over game audio, per-app volume/mixer direction, BT audio decision). |
| **S166** | **Device Localization & Accessibility Polish** | Shell/OS UI localization reusing the S150 web convention (en + de draft, locale/timezone/date/number formats, DE keyboard layout/umlauts + font coverage), accessibility sign-off (high-contrast/OLED human check, screen-reader/eye-tracking pass, focus order, text-scale/reduce-motion coverage across screens), input polish: button remapping, rear buttons, multi-controller assignment, haptics/rumble tuning. |
| **S167** | **Store & Library Experience Maturity** | Download queue polish (pause/resume/retry/ETA), update notifications/changelog in shell, install-from-SD/USB path, library sort/filter/favorites/search with OSK typing (S35 parked), Store error recovery/offline cache, screenshots/gallery export/share/recording. |
| **S168** | **Networking & Bluetooth Maturity** | Wi-Fi reconnect regression + captive-portal/DNS fixes, hidden/WPA3 networks, BT gamepad pairing end-to-end human E2E and reconnect-after-suspend, multi-controller behavior, network diagnostics screen, dev SSH bringup UX. |

### Optional feature bets (only after the above, or if funded)

- **S169 — Dedicated Audio Service** (per-app volume/mix, shell sounds over game audio, BT A2DP).
- **S170 — Input Service** (remapping, gyro, multi-controller assignment), **VRR/HDR**,
  **screenshot recording/share**, **PPSSPP/libretro emulator sample**, **NVIDIA NVK/Zink
  backend** (needs Vulkan first), or unparking **S20** (native media/browser).

## Recommended order (parallel-aware; canonical in the spec roadmap)

1. **S131 ∥ S159 → S160; S161 alongside → S162** — S131 (pulled forward) unlocks S162;
   S159 fixes the stale-kernel install risk; S161 is the leverage sprint (automated
   input/UI/soak retires dozens of parked human checks); S160/S162 close installer UX and
   diagnostics.
2. **S163 ∥ S164** — security/release operations and storage/data lifecycle (S163 code can
   start earlier and trail; S164 feeds S167 storage/cleanup hooks and S166 strings).
3. **S165 ∥ S168 → S166 → S167** — power/thermal/display/audio and networking/BT in parallel,
   then localization/accessibility keys, then Store/Library UX (serialize shell/i18n edits;
   S166 waits on S160/S164/S165 strings or stable keys).
4. Optional **S169 ∥ S170** feature bets (ADR-first) after S165/S166/S161.

Small non-sprint follow-ups worth folding into S159/S162: installer `wipefs` retest, old-kernel
A/B gap, log rotation, P5–P7 testing gaps, stale docs/pins. Parked checks and open follow-ups
stay authoritative in [`STATUS.md`](STATUS.md); written spec/roadmap status for shipped work is
`playos-spec/src/sprints/roadmap.md` (see the absolute GitHub URL below).

- PlayOS spec roadmap: https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/roadmap.md
- Phase roadmap: [`playos-roadmap.md`](playos-roadmap.md)

## Sprint documents (specified 2027-01-02, implementation-ready)

- [Sprint 159 — Boot, Update and Rollback Integrity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-159.md)
- [Sprint 160 — Installer and Recovery UX Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-160.md)
- [Sprint 161 — Device QA, CI and Validation Automation](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-161.md)
- [Sprint 162 — Diagnostics, Logging and Support Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-162.md)
- [Sprint 163 — Security and Release Operations Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-163.md)
- [Sprint 164 — Storage and Data Lifecycle](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-164.md)
- [Sprint 165 — Power, Thermal, Display and Audio Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-165.md)
- [Sprint 166 — Device Localization and Accessibility Polish](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-166.md)
- [Sprint 167 — Store and Library Experience Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-167.md)
- [Sprint 168 — Networking and Bluetooth Maturity](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-168.md)
- [Sprint 169 — Dedicated Audio Service (optional)](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-169.md)
- [Sprint 170 — Input Service (optional)](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-170.md)
