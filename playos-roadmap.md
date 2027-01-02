# PlayOS roadmap — maturity & polish

> **scope** PlayOS-focused roadmap for the maturity/polish sprints S159–S170 in three
> phases · **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/Sprint-159.md` … `Sprint-170.md`; evidence in
> [`playos-maturity.md`](playos-maturity.md), shipped/gated tracks in
> `playos-spec/src/sprints/roadmap.md` · **cost** ~1k tokens

> **Status: specified 2027-01-02 in `playos-spec`** — sprint docs S159–S170 are written,
implementation-ready, implementation not started. The existing operator/legal-gated queue
(S151–S153, S155–S157, optional S131/S65→S66) is separate and stays in the spec roadmap.
S162 requires S131 first. See [`playos-maturity.md`](playos-maturity.md) for the evidence and
full scope of each sprint.

## Phase 1 — Reliability & verification foundations

*Do first: closes stale-kernel/boot/installer risks and makes later verification automatic.*

- **S159 — Boot, Update & Rollback Integrity:** complete A/B payload (kernel/boot), rollback +
  boot-manager re-verification, boot-time budget (<5 s live, 3.28 s installed), post-update
  Wi-Fi reconnect, installer `wipefs`/reinstall and power-cut update tests.
- **S160 — Installer & Recovery UX Maturity:** no-DRM F3 console fallback, failure cards,
  standalone installer rerun, recovery actions, installer/recovery input (controller/touch/OSK),
  destructive-action holds and messaging.
- **S161 — Device QA, CI & Validation Automation:** aggregate/root host-test CI, uinput/evdev
  injection for automated controller/touch UI matrices and frame timings (retires parked
  checks), nightly QEMU boot/pivot/update/recovery smoke, on-device Ally smoke, shell
  visual/perf baselines, soak suite.
- **S162 — Diagnostics, Logging & Support Maturity:** ship S131 crash/support bundles, log
  rotation/retention/redaction, on-device report/export flow, health/doctor summary,
  `playos-ctl` (P7), hostname (P5), dev-image tools (P6), DRM panic verification.

## Phase 2 — Security, data & storage

*Then harden release operations and own the user's data lifecycle.*

- **S163 — Security & Release Operations Maturity:** production Secure Boot/key ceremony plan,
  production signing-key separation/rotation, manifest-signature enforcement rollout, SBOM/vuln
  scanning, backup/restore + offsite restic automation, operator check closure, release runbook
  verification.
- **S164 — Storage & Data Lifecycle:** S140 microSD Ally hardware validation, storage
  usage/cleanup UI, uninstall leftover cleanup, save export/backup/restore, cloud-save conflict
  UX, factory-reset/profile-deletion scopes, low-storage warnings.

## Phase 3 — Device experience polish

*Finally polish the day-to-day console experience.*

- **S165 — Power, Thermal, Display & Audio Maturity:** S125 AC/DC/ON_BATTERY behavior, TDP/fan/
  thermal measurements, suspend/resume soak, battery health/charge limit, refresh/VRR/HDR
  settings, panel overdrive, audio gaps (shell sounds over game audio, per-app volume, BT audio).
- **S166 — Device Localization & Accessibility Polish:** shell/OS UI i18n (reuse S150 web
  convention, en + de draft, locale/timezone/keyboard layouts/fonts), accessibility sign-off
  (high-contrast/OLED, screen reader, focus order, text scale/reduce motion), input polish
  (remapping, rear buttons, multi-controller, haptics).
- **S167 — Store & Library Experience Maturity:** download queue pause/resume/retry/ETA, update
  notifications/changelog, install-from-SD/USB, library sort/filter/favorites/search + OSK
  typing, Store offline/error recovery, screenshot gallery export/share/recording.
- **S168 — Networking & Bluetooth Maturity:** Wi-Fi reconnect/captive-portal/DNS fixes,
  hidden/WPA3 networks, Bluetooth gamepad pairing E2E + reconnect after suspend,
  multi-controller behavior, network diagnostics screen, dev SSH bringup UX.

## Optional feature bets (after the phases, or if funded)

- **S169 — Dedicated Audio Service:** per-app volume/mix, shell sounds over game audio, BT A2DP.
- **S170 — Input Service:** remapping, gyro, multi-controller assignment; also possible:
  VRR/HDR, screenshot recording/share, PPSSPP/libretro emulator sample, NVIDIA NVK/Zink
  backend (after Vulkan), or unparking S20 (native media/browser).

## Spec documents (playos-spec)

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
