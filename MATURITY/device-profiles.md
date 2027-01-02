# device-profiles — maturity review (per-device contract and reference devices)

> **scope** maturity and completeness review of the device-profile contract and
> `playos-reference-devices` (per-device TOML profiles, build-time export, runtime API,
> consumer mappings) · **last-verified** 2027-01-02 · **source of truth**
> [`MODULES/device-profiles.md`](../MODULES/device-profiles.md), `STATUS.md` parked checks,
> `playos-reference-devices/` · **cost** ~0.8k tokens

**Verdict: implemented end-to-end, thin hardware coverage.** Profiles S86–S89 are implemented
and the runtime API is shipped; only `rog-ally` is hardware-validated, and the page predates
S157 (device compatibility registry/certification), its natural successor.

## Shipped / evidence

- S86–S89 done: `device-profile-v1` contract/schema/validator, build-time export + per-target
  Buildroot selection, runtime loader + `playos_device_*` public API, consumer migration
  (compositor/shell/overlay/devd/CLI) with diagnostics.
- Three profiles exist: `rog-ally`, `generic-desktop`, `asus-ultrabook`.

## Findings (2027-01-02)

| ID | Severity | Status | Finding |
|---|---|---|---|
| DEV-01 | High | open, documented | Only `rog-ally` validated on hardware; `generic-desktop` and `asus-ultrabook` are reference-only — untested build/boot path. |
| DEV-02 | Medium | parked | §Parked 19 (S87 full image builds/assertions) and §Parked 22 (S89 hardware/emulator feel checks) still open. |
| DEV-03 | Medium | open, documented | No profile conformance/CI evidence path (no `playos device check` coverage) in the module page; profiles are only schema/build validated. |
| DEV-04 | Medium | open, documented | S157 (`device-registry-v1`, `device check`, conformance/tier/certification) is the successor and is not referenced from the device-profiles page — readers get a pre-S157 view. |

## Completeness

- Contract → export → runtime API → consumers is complete; no missing profile mechanism.
- Device coverage/completeness: 1 of 3 profiles hardware-validated; per-device registry,
  conformance and certification are S157 scope (operator/legal-gated), not implemented here.

## Stale claims to refresh in [MODULES/device-profiles.md](../MODULES/device-profiles.md)

- Page `last-verified` 2026-12-25; add the S157 registry/conformance relationship and
  conformance evidence state; note `playos device check` successor.

## Proposed polish sprints (placeholders — no sprint doc yet)

- **device-profiles: cross-device verification** — build/boot/exercise `generic-desktop`
  (QEMU/host) and `asus-ultrabook` profiles, record evidence or mark reference-only.
- **device-profiles: conformance CI smoke** — add per-profile `playos device check`/schema
  validation to CI and link the S157 registry flow from the page.
- **device-profiles: parked-check closure** — close or re-park §Parked 19/22 with recorded
  evidence; refresh the page to 2027-01.

See [`MATURITY/README.md`](README.md) · OS review [`playos-maturity.md`](../playos-maturity.md).
