# PlayOS roadmap — maturity & polish

> **scope** PlayOS-focused roadmap for the maturity/polish sprints S159–S170 in three
> phases, plus proposed module-level polish sprint **placeholders** (2027-01-02) ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/Sprint-159.md` … `Sprint-170.md`;
> evidence in [`playos-maturity.md`](playos-maturity.md) and [`MATURITY/`](MATURITY/README.md),
> shipped/gated tracks in `playos-spec/src/sprints/roadmap.md` · **cost** ~3.4k tokens

> **Execution order (parallel-aware):** Phase 1 **S131 ∥ S159 → S160; S161 alongside → S162**;
> Phase 2 **S163 ∥ S164**; Phase 3 **S165 ∥ S168 → S166 → S167** (shell/i18n serialized);
> optional **S169 ∥ S170** last. Canonical per-sprint order and parallel groups: spec
> `roadmap.md` §"Unimplemented sprint review and reorganized order (2027-01-02)".
>
> **Status: specified 2027-01-02 in `playos-spec`** — sprint docs S159–S170 are written,
implementation-ready, implementation not started. The existing operator/legal-gated and
account/web lanes (S151–S153, S155–S157, S172–S173, S175, S176 Part B, S178–S181, S183,
optional S65→S66) are separate and stay in the spec roadmap; **S131 (optional in title) is
pulled forward as the prerequisite of S162**. See [`playos-maturity.md`](playos-maturity.md) for the evidence and
full scope of each sprint, and [`MATURITY/README.md`](MATURITY/README.md) for the per-module
reviews behind the sprint placeholders in the last section.

## Phase 1 — Reliability & verification foundations

*Do first: closes stale-kernel/boot/installer risks and makes later verification automatic.*

- **S131 — Crash Reporting, Diagnostics and Support Bundles *(prerequisite of S162)***:
  bounded/redacted `playos report` support bundles, structured crash evidence, `playos crash`
  integration — pulled forward in the reorganized order although optional in title.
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
- **S164 — Storage & Data Lifecycle:** storage usage/cleanup UI, uninstall leftover cleanup,
  removable-storage flows (S140 microSD closed 2027-01-02, Ally evidence incl. ext4), save
  export/backup/restore, cloud-save conflict UX, factory-reset/profile-deletion scopes,
  low-storage warnings.

## Phase 3 — Device experience polish

*Finally polish the day-to-day console experience.*

- **S165 — Power, Thermal, Display & Audio Maturity *(parallel with S168)*:** S125 AC/DC/ON_BATTERY behavior, TDP/fan/
  thermal measurements, suspend/resume soak, battery health/charge limit, refresh/VRR/HDR
  settings, panel overdrive, audio gaps (shell sounds over game audio, per-app volume, BT audio).
- **S166 — Device Localization & Accessibility Polish *(+after S160/S164/S165 strings; serialize with S167)*:** shell/OS UI i18n (reuse S150 web
  convention, en + de draft, locale/timezone/keyboard layouts/fonts), accessibility sign-off
  (high-contrast/OLED, screen reader, focus order, text scale/reduce motion), input polish
  (remapping, rear buttons, multi-controller, haptics).
- **S167 — Store & Library Experience Maturity *(after S161/S164 + S166)*:** download queue pause/resume/retry/ETA, update
  notifications/changelog, install-from-SD/USB, library sort/filter/favorites/search + OSK
  typing, Store offline/error recovery, screenshot gallery export/share/recording.
- **S168 — Networking & Bluetooth Maturity *(parallel with S165/S166/S167; shell edits coordinate)*:** Wi-Fi reconnect/captive-portal/DNS fixes,
  hidden/WPA3 networks, Bluetooth gamepad pairing E2E + reconnect after suspend,
  multi-controller behavior, network diagnostics screen, dev SSH bringup UX.

## Optional feature bets (after the phases, or if funded)

- **S169 — Dedicated Audio Service:** per-app volume/mix, shell sounds over game audio, BT A2DP.
- **S170 — Input Service:** remapping, gyro, multi-controller assignment; also possible:
  VRR/HDR, screenshot recording/share, PPSSPP/libretro emulator sample, NVIDIA NVK/Zink
  backend (after Vulkan), or unparking S20 (native media/browser).

## Module maturity polish — sprint placeholders (2027-01-02)

**Placeholders only — no sprint documents are written and no `playos-spec` sprint IDs are
allocated.** Each comes from the 2027-01-02 per-module reviews in [`MATURITY/`](MATURITY/README.md);
promote a placeholder to a real sprint (`playos-spec/src/sprints/Sprint-NNN.md`) when scheduled.
The SDK placeholders below are expanded into phases, ordering and gates in
[`sdk-roadmap.md`](sdk-roadmap.md).

| Module (review) | Placeholder sprint | One-line scope |
|---|---|---|
| [init](MATURITY/init.md) | init: PID-1 `game_id` validation parity | reuse `valid_game_id()` on device launch, host tests + QEMU check |
| [init](MATURITY/init.md) | init: game-stop escalation and async update | SIGTERM→SIGKILL timeout, `ApplyUpdate` off IPC worker, shared helpers |
| [init](MATURITY/init.md) | init: verification closure | run seccomp suite on QEMU/device, refresh counts, close/re-park parked checks |
| [compositor](MATURITY/compositor.md) | compositor: trust boundary enforcement | `SO_PEERCRED` gid check at `playos_manager_bind`, stale docblocks, tests (G-036) |
| [compositor](MATURITY/compositor.md) | compositor: state-machine test coverage | register headless/nested tests with `add_test`; state machine/IPC parser tests |
| [compositor](MATURITY/compositor.md) | compositor: backend/config hygiene | reject unknown `PLAYOS_BACKEND`; route stderr through logging layer |
| [compositor](MATURITY/compositor.md) | compositor: advertise xdg fullscreen state for game surfaces | send xdg-toplevel fullscreen configure state for the game role per game-window-contract; spec + test; fixes SDL/raylib `SDL_WINDOW_FULLSCREEN` |
| [platform-api](MATURITY/platform-api.md) | platform-api: ABI and build hygiene | touch prototypes inside `extern "C"`, `-Wall -Wextra`, C++ header smoke test |
| [platform-api](MATURITY/platform-api.md) | platform-api: storage durability | `fsync` in atomic write or correct the crash-safety contract |
| [platform-api](MATURITY/platform-api.md) | platform-api: IPC reply parsing | frame magic/length validation instead of substring match |
| [runtime](MATURITY/runtime.md) | runtime: client hardening | fix `shell_poll_json` leak; reject every `*Error` reply type with tests |
| [runtime](MATURITY/runtime.md) | runtime: JSON builder | one escaping/truncation helper for all wire JSON splice sites |
| [refdistro](MATURITY/refdistro.md) | installer: disk-selection correctness | replace strip-digit derivations with `disk_name_of`, host fixtures (RD-01) |
| [refdistro](MATURITY/refdistro.md) | net: untrusted-input hardening | SSID escaper for JSON/`SET_NETWORK`, `-Wall -Wextra` on `playos-net` (RD-02/03) |
| [refdistro](MATURITY/refdistro.md) | refdistro: module audit refresh | review/document bt/account/cloud/sdl3/store-worker, update package counts |
| [refdistro](MATURITY/refdistro.md) | installer/recovery test seams | host tests for install engine step machine and recovery render path |
| [samples](MATURITY/samples.md) | samples: canonical lifecycle helper | shared background/suspend idiom; fix `sdk-reference` + 10 `continue` samples |
| [samples](MATURITY/samples.md) | samples: warning-flag sweep | `-Wall -Wextra` on every sample and fix fallout |
| [samples](MATURITY/samples.md) | samples: behavioural test harness | headless lifecycle/exit smoke per sample; refresh page counts |
| [tools](MATURITY/tools.md) | sdk: ABI gate | fail device/emulator builds on non-musl ELF interpreter (TOOLS-01) |
| [tools](MATURITY/tools.md) | tools: CI guards and id parsing | wire protocol-sync + large-deletion guards, Python `GAME_ID` parse, fail missing `bin/game` |
| [tools](MATURITY/tools.md) | tools: module page refresh | sync ABI/commands/templates/CI facts (close TOOLS-08/03) |
| [sdk](MATURITY/sdk.md) | sdk: ABI gate and build-script correctness | fail non-musl binaries/missing `bin/game` in build scripts; safe `GAME_ID` parse |
| [sdk](MATURITY/sdk.md) | sdk: exported-SDK PR CI smoke | cached exported SDK runs `smoke.sh`/template matrix; wire orphan guards + doc check |
| [sdk](MATURITY/sdk.md) | sdk: FFI and template closure | compile/link Rust + Zig starters, prove 9-template build matrix in CI |
| [sdk](MATURITY/sdk.md) | sdk: playos_sdl parity (rumble, controller identity/hotplug) | wire SDL virtual-joystick `Rumble`/`RumbleTriggers` → `playos_input_*`, vendor/product/name from `PlayOSControllerInfo`, generation hotplug |
| [sdk](MATURITY/sdk.md) | sdk: framework policy and decision guide | document optional raylib/SDL3/raw-GL choice matrix, pinned-framework policy, no-new-engines rule (S174 for glibc games) |
| [sdk](MATURITY/sdk.md) | sdk: truth refresh | sync SDK module pages/docs/AGENTS (pin, version, template/MCP/doc counts, dates) |
| [sdk](MATURITY/sdk.md) | sdk: session/acceptance size alignment | reconcile compositor 1920×1080 nested floor with `session --size` + S139 expectation (SDK-09) |
| [sdk](MATURITY/sdk.md) | sdk: on-device acceptance pass | record context/explain/mcp, session `--screenshot`, asset/locale, pixel baseline |
| [sdk](MATURITY/sdk.md) | sdk: S131 delivery | implement S131 crash diagnostics/support bundles (pulled forward as S162 prerequisite) |
| [device-profiles](MATURITY/device-profiles.md) | device-profiles: cross-device verification | build/boot/exercise `generic-desktop` + `asus-ultrabook`; record evidence |
| [device-profiles](MATURITY/device-profiles.md) | device-profiles: conformance CI smoke | per-profile `playos device check`/schema validation; link S157 registry flow |
| [device-profiles](MATURITY/device-profiles.md) | device-profiles: parked-check closure | close/re-park §Parked 19/22; refresh page to 2027-01 |
| [sdl3-porting](MATURITY/sdl3-porting.md) | sdl3: second port and checklist hardening | port a second C/C++ SDL3 project; reusable checklist/recipe |
| [sdl3-porting](MATURITY/sdl3-porting.md) | sdl3: on-device acceptance | controller/gamepad, audio, suspend soak, production image; close parked 23/26 |
| [sdl3-porting](MATURITY/sdl3-porting.md) | sdl3: emulator input verification | verify SDL3 input in the emulator profile or document limitation |
| Cross-cutting docs | module page refresh (all modules) | re-date/sync stale module pages (init, runtime, platform-api, compositor, refdistro, samples, tools) |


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
