# Device profiles — hardware contract and runtime wiring

> **module** cross-cutting: `playos-reference-devices` profiles → image artifact → runtime consumers ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/device-profiles.md` and
> `playos-spec/schemas/device-profile-v1.json` (Sprint 86), `playos-spec/src/sprints/Sprint-86.md`–`Sprint-89.md`, and S157 (device registry/`playos device check` successor) ·
> **cost** ~2.6k tokens

## What it is

Per-device hardware metadata and the planned contract that lets PlayOS describe a device's
input mappings, display defaults and supported capabilities without forking the shell,
compositor or platform API per device. The authoring source is
`playos-reference-devices/<device>/device-profile.toml`; the three profiles are `rog-ally`,
`generic-desktop` and `asus-ultrabook`.

**Hardware validation:** only `rog-ally` is validated on hardware; `generic-desktop` and
`asus-ultrabook` are reference-only. S157 (registry/conformance/certification, Lane U,
specified 2027-01-02) extends this contract — see [`MATURITY/device-profiles.md`](../MATURITY/device-profiles.md).

## Current state (2026-12-25; refreshed 2027-01-02)

- **S86 done:** normative v1 contract + JSON schema + validated/normalized profiles and
  fixtures/CI in `playos-reference-devices` (`bd9c9ef`).
- **S87 done:** build-time export and per-target selection are wired in `playos-refdistro`
  (`0f780a2`):
  - `playos-reference-devices` pinned by `PLAYOS_REFERENCE_DEVICES_COMMIT=bd9c9ef…` in
    `versions.lock`, cloned/checked out into `src/playos-reference-devices` by `make setup`;
  - `scripts/export-device-profile.py` (stdlib-only, mirrors the v1 schema) validates TOML,
    emits canonical JSON and a SHA-256 sidecar, and fails on invalid/missing/mismatched profiles;
  - Buildroot package `playos-device-profile` installs
    `/usr/share/playos/device-profile.json` + `/usr/share/playos/device-profile.sha256`;
  - all five defconfigs select an explicit profile (Ally dev/prod → `rog-ally`;
    QEMU/emulator/Intel → `generic-desktop`), enforced by `scripts/verify-versions.sh`;
  - `scripts/check-device-profile.sh` asserts the installed id/schema/hash in target,
    squashfs and cpio artifacts; image workflows run it automatically; a lightweight
    `device-profile.yml` CI workflow runs exporter/fixture/schema-drift tests.
- **S88 done:** `playos-platform-api` `a55670b` (now `66ff051`) added the public
  `playos_device_*` API (`include/playos/playos_device.h`: identity/hash, capability
  supported/probed/effective, input action/alias, display defaults, built-in generic
  fallback, cached stdlib JSON loader, probe hooks; `test_device` 8/8); `playos-init`
  `3758054` logs the installed profile id/schema/hash and exposes them in QueryStatus
  (`ctest` 14/14). QEMU `generic-desktop` and Ally `rog-ally` boot/API evidence recorded in
  Sprint 88 Result.
- **S89 done:** compositor `1d8ea05` reserved-action intercept, shell `ef18772`
  reserved/volume mapping, overlay `e5fd077` actions and libplayos evdev reserved mapping
  resolve through the profile API with built-in Xbox/ASUS fallbacks; `playos-devd`
  `device_profile` op + `doctor` check and `playos-dev device-profile` expose the read-only
  capability/mismatch table. Standard face buttons stay on the controller DB + face-swap
  path; physical button/volume human checks are parked (see Sprint 89 Result).
  - reserved Home/System and Quick Settings aliases in `playos-compositor/src/system_button.c`,
    `playos-shell/src/input.c`, `playos-overlay/main.c` and `playos-platform-api`'s evdev
    backend;
  - Ally xpad face-swap quirk and virtual-gamepad dev preference in shell/overlay input;
  - hardware volume-key handling in shell/overlay;
  - display refresh/size defaults partly from EDID/probing, not a profile.
- Profiles map ROG Ally to Armoury Crate Home / Command Center Quick Settings, 1920×1080@120,
  touch/brightness/battery/overlay capabilities; generic desktop to keyboard+mouse 60 Hz;
  Ultrabook to keyboard/touchpad 60 Hz with NVIDIA reference notes. Only ROG Ally has
  hardware validation.

## Target design (Sprints 86–89)

```text
playos-reference-devices/*/device-profile.toml   (authoring, TOML, schema v1)
        │  S86: spec contract + JSON schema + validation
        ▼
playos-spec/src/device-profiles.md + schemas/device-profile-v1.json
        │  S87: build-time validate/export, per-target selection (done)
        ▼
/usr/share/playos/device-profile.json          (read-only image artifact, + .sha256 sidecar)
        │  S88: cached libplayos loader + playos_device_* API
        ▼
playos-init boot log/status   playos-platform-api   S89 consumers:
                                                  compositor / shell / overlay / evdev
```

### Contract and precedence

- **Authoring format:** TOML `device-profile.toml`, `schema_version = 1`, sections `[device]`,
  `[input]`, `[display]`, `[capabilities]`.
- **Runtime artifact:** normalized JSON generated at build; strict schema validation and
  fail-fast at build time. Runtime tolerates unknown future keys and falls back to a built-in
  generic profile with one warning if the file is missing/malformed/unsupported.
- **Capability merge:** profile declares *supported/expected policy*; runtime probes declare
  *present hardware*; effective capability = supported AND probed. A mismatch is visible in
  diagnostics, not fatal.
- **Display:** EDID/probed facts win over profile defaults; profile provides defaults/fallback
  only.
- **Input actions:** stable logical action names and aliases; profile mapping wins, built-in
  Xbox/ASUS aliases remain as fallback. Reserved-button security boundary stays in
  compositor/libplayos (games must never receive reserved actions).
- **Quirks:** Ally xpad face-swap, Armoury Crate/Command Center/volume aliases are profile
  data with built-in fallback; no profile write/mutation path from `/data` or games.

### Target selection (S87, implemented)

| Target defconfig(s) | Profile id |
|---|---|
| `playos_ally_defconfig`, `playos_ally_production_defconfig` | `rog-ally` |
| `playos_qemu_x86_64_defconfig`, `playos_emulator_defconfig` | `generic-desktop` |
| `playos_intel_pc_defconfig` | `generic-desktop` (Ultrabook stays reference-only until bring-up) |

`verify-versions.sh` fails on empty/unknown/mismapped selection; the exporter fails the
package build if the TOML is invalid, missing or its `device.id` differs from the selection.

## Sprint path

| Sprint | Outcome | Repos |
|---|---|---|
| [Sprint 86](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-86.md) | Device profile contract + schema + normalized/validated profiles | `playos-spec`, `playos-reference-devices` |
| [Sprint 87](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-87.md) | Build-time export, reference-devices pin, installed profile per image, CI assertions | `playos-refdistro`, `playos-reference-devices` (pin) |
| [Sprint 88](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-88.md) | Runtime loader, `playos_device_*` public API, init log/status, fallback tests | `playos-platform-api`, `playos-init` |
| [Sprint 89](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-89.md) | Consumer migration (compositor/shell/overlay/evdev), quirk cleanup, dev diagnostics, QEMU/Ally validation | `playos-compositor`, `playos-shell`, `playos-refdistro`, `playos-platform-api`, `playos-tools` |

## Where to change what

| Task | File / owner |
|---|---|
| Change profile schema or capability/action vocabulary | `playos-spec/src/device-profiles.md`, `playos-spec/schemas/device-profile-v1.json` (S86) |
| Add or edit a device profile | `playos-reference-devices/<device>/device-profile.toml` + README/validation checklist |
| Change which profile a target selects or how it is installed | `playos-refdistro` defconfigs (`BR2_PLAYOS_DEVICE_PROFILE`) + `br2-external/package/playos-device-profile/` + `scripts/export-device-profile.py` + `versions.lock` (S87) |
| Change runtime loading/query API or capability merge | `playos-platform-api` loader + `include/playos/playos_device.h` (S88) |
| Change device-specific input mapping/quirks | `playos-compositor/src/system_button.c`, `playos-shell/src/input.c`, `playos-refdistro/src/playos-overlay/main.c`, `playos-platform-api/src/backends/backend_evdev.c` (S89) |
| Inspect active profile/capabilities/mismatches | `playos-dev doctor` / profile diagnostics in `playos-tools` + `playos-devd` (S89) |

## Validation and gaps

- **S96 hardware probes available:** 7.4 Ally `platform_profile` and Armoury attributes are
  enabled (S96); the S88 default probes check platform_profile, Armoury `ppt_pl1_spl`/`panel_overdrive`,
  battery charge threshold, `/sys/class/bluetooth`, etc. Ally inventory and profile-switch
  evidence live in `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-96.md`.
- **S87 evidence:** `make device-profile-test` (exporter↔schema drift, deterministic export,
  valid/invalid fixtures, id mismatch); Buildroot `playos-device-profile` rebuilt in
  `output/ally` → `/usr/share/playos/device-profile.json` `id=rog-ally` sha256 `1f11ba20…`,
  verified via `scripts/check-device-profile.sh` against target, synthetic squashfs and cpio;
  CI Device Profile Export Check run `51775040428` **success** (refdistro `0f780a2`).
- **Still open:** physical button/volume/face-swap/quit human checks and an emulator run
  (S89 parked); full per-target image rebuilds
  with the new package run on the next CI builds (assertion steps now added to all image
  workflows); `asus-ultrabook` remains reference-only until a bring-up target selects it.
- Track status in [`../STATUS.md`](../STATUS.md) and the sprint Result sections.
- Do not treat the installed profile as runtime behavior until S88/S89 land; the current
  runtime remains capability-probing + per-target defconfigs.

## Read next

- `playos-spec/src/device-profiles.md` (S86; contract)
- `playos-reference-devices/AGENTS.md`, `README.md`, `ROADMAP.md`, `gen-context.md`
- Sprints 86–89 in `playos-spec/src/sprints/`
- `playos-memorymap/STATUS.md` §Next up and §Pins vs HEAD
