# ARM device support — initial roadmap

> **scope** what it would take to run PlayOS on ARM64 devices: verdict and re-open triggers, phases A0–A6, workstreams, effort, hardware, gates, anti-patterns ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/device-roadmap.md` (§2.3 ARM evaluation, §4/§5 device waves — `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/device-roadmap.md`), `playos-spec/src/{architecture,device-profiles,package-format,security-model}.md` ·
> **cost** ~2.8k tokens

## Verdict (2027-01-02)

ARM is **not a 2027 target**; PlayOS is x86_64 only (x86_64 EFI payload, x86_64 musl
toolchain, `package-format.md` pins `architecture: x86_64`). The ARM handheld volume that
exists is an Android/embedded market with locked bootloaders, vendor Android firmware and
proprietary Adreno/Mali GPU blobs — no UEFI/ACPI PC boot path. The addressable ARM-Linux
console segment is only emerging in 2026–2027, driven by Valve:

- **SteamOS on Arm** shipped with the Steam Frame (VR, Sep 2026); modders booted SteamOS
  ARM on Snapdragon Android handhelds (AYANEO Pocket S2, Konkr FIT) within days — gamepad
  support only, not full OS compatibility; **Armada OS** (Dec 2026) brings SteamOS-like
  UX to Android handhelds; Proton ARM64 work is starting.
- **Windows-on-Arm PCs** are real (Snapdragon X2 Elite laptops, Nvidia **RTX Spark**,
  Oct–Dec 2026) with UEFI/ACPI, but x86 compatibility gaps remain and there is **no ARM
  handheld PC in volume** (Qualcomm has not ruled one out, Sep 2026).
- **ARM SBCs/mini-PCs** (Raspberry Pi 5, RK3588) run mainline Linux but are not
  gaming-class console hardware.

**Re-open triggers** (any one; re-score in `device-roadmap.md` §5 quarterly):

1. an ARM handheld PC with **open UEFI/ACPI or DT+U-Boot boot and mainline GPU support**
   ships in volume;
2. the **SteamOS-on-Arm / Armada ecosystem** stabilises enough to reuse its kernel/GPU
   enablement (or mainline Adreno/Snapdragon X2 GPU support matures);
3. a **Store/SDK/OEM case** (publisher demand or an OEM offer — S157/S173).

**Scope if triggered:** ARM64 Linux console OS on open-boot hardware — SBC/mini-PC first,
then Windows-on-Arm PCs, then ARM handhelds only if a vendor opens boot. **Out of scope:**
locked Android handhelds, phones, dedicated consoles, VR (Steam Frame), 32-bit ARM.

## Why this is a platform project, not a device port

| Area | x86_64 today | ARM64 needs |
|---|---|---|
| Boot | `EFI/BOOT/BOOTX64.EFI` (kernel+initramfs EFI stub), `boot.json` A/B slots, 3-strike rollback | arm64 EFI stub (WoA PCs) **or** DT + U-Boot/UEFI (SBC/handhelds); boot manager, A/B, rollback, recovery adapted; no PC firmware on Android handhelds |
| Init | `playos-init` static musl | aarch64 compile of every C component (musl arm64) |
| GPU / compositor | `amdgpu`/`i915`/`xe`, Mesa radeonsi/iris, wlroots 0.20 DRM/EGL/GLES2 | Freedreno (Adreno/Qualcomm), Panfrost + PanVK (Mali), V3D (Pi 5); Mesa versions; no closed-blob dependency |
| Shell / overlay | Raylib 6.0, LVGL, evdev input | aarch64 builds; same input/touch/OSK contracts |
| Audio | HDA/ACP + Realtek/Cirrus amps | SOF / SoundWire / ALSA UCM, Qualcomm WCD / simple-card codec quirks |
| Power / thermal | AMD P-State/EPP, Intel P-State, ACPI, ASUS WMI, k10temp | SCMI, cpufreq, PMIC, thermal zones; battery/charge-limit/TDP semantics differ per SoC |
| Wireless | MediaTek/Intel/RTL + firmware | Adreno/ath, Qualcomm, CYW/Synaptics drivers + firmware; userspace (wpa_supplicant, BlueZ private D-Bus) unchanged |
| Device identity | DMI/SMBIOS matching, `device-profile.toml` v1 | DT `compatible` (or SMBIOS on WoA); profile v2 needs optional `arch`/`soc`/`dt_compatible` |
| Security | Landlock + seccomp-BPF + cred drop, `test_security` | arm64 parity verification (both exist on arm64), sandbox/syscall audit |
| Runtime / API | `libplayos` 0.13.0, `playos-runtime` trusted IPC, verify, Wayland protocol | aarch64 builds + tests |
| SDK / toolchain | musl x86_64 cross toolchain bundle (`sdk/toolchain/`), raylib/SDL3, CMake/Meson, `playos` CLI | aarch64 musl cross toolchain + sysroot + libs, SDK profiles, templates, CLI arch selection |
| Packaging / Store | `package-format.md` pins `architecture: x86_64`; manifest allows `aarch64`; gpk + signed `catalog-v1` + worker + deltas (S132) | allow `aarch64` gpk (multi-arch catalogs or per-package arch), worker architecture matching, per-arch deltas, Store UI arch display |
| Images / CI | Buildroot x86_64 defconfigs, QEMU x86_64 boot smoke | Buildroot arm64 defconfigs, firmware packages, cross-build CI + QEMU aarch64 smoke (hosted arm64 runners or self-hosted) |
| Games | Store catalog x86_64 binaries | native ARM64 rebuilds of SDK samples/templates (raylib/SDL3 support ARM64); x86→ARM translation (FEX/Box64) is a separate decision |

## Phases

### A0 — Feasibility spike (1–2 sprints; go/no-go gate)

Prove the stack on one cheap open-boot board before any product commitment.

- **Hardware:** Raspberry Pi 5 (BCM2712, V3D/Mesa, mainline) or RK3588 SBC (Mali G610,
  Panfrost/PanVK) — ~€100–200; stretch: an unlocked Snapdragon handheld running mainline
  (postmarketOS/Armada).
- **Tasks:** aarch64 musl toolchain + Buildroot defconfig; minimal arm64 kernel + initramfs
  + static init boot; DRM + wlroots + Mesa (V3D or Panfrost) + EGL; Raylib aarch64 build +
  one sample; evdev input; audio (simple-card); collect boot time, renderer string, FPS,
  suspend/audio gaps.
- **Exit:** go/no-go report per subsystem + re-estimated effort; no product branches change.

### A1 — Contract and boot model (2–3 sprints, after A0)

- **ADR:** ARM64 support (targets, boot model, DT vs UEFI, arch detection, translation
  boundary).
- **Spec:** `architecture.md` + `device-profiles.md` v2 additions (`arch`, `soc`,
  `dt_compatible`), `package-format.md` per-arch gpk rule, boot contract for DT/U-Boot and
  arm64 EFI (boot.json/A/B), `security-model.md` arm64 parity note.
- **Init/boot:** arm64 kernel config, initramfs, A/B + rollback, recovery;
  `playos_arm64_*_defconfig` skeleton in `playos-refdistro`.

### A2 — Core runtime port (4–6 sprints, after A1)

- Build all C components for aarch64: `playos-init`, `playos-compositor` (wlroots/DRM/
  EGL), `playos-shell` (Raylib), `playos-runtime` + `libplayos-trusted`/verify,
  `playos-platform-api`, overlay (LVGL), recovery (`wl_shm`), net/BlueZ.
- Kernel/Mesa/firmware: arm64 defconfig, GPU driver (Freedreno/Panfrost/V3D), firmware
  packaging, SOF/UCM audio, Wi-Fi/BT firmware, power (SCMI/cpufreq/thermal/PMIC),
  suspend/resume, brightness; device-profile runtime probing per arch.
- CI: aarch64 cross-build of all components; QEMU aarch64 boot smoke.

### A3 — SDK, toolchain and packaging (3–4 sprints, parallel with A2)

- Export aarch64 musl toolchain/sysroot/libs (`playos-refdistro/scripts/export-sdk.sh`);
  SDK profiles (`build-device` → arm64), templates/samples build aarch64 (raylib/SDL3);
  `playos` CLI arch selection (`sdk info`, `build`, `run`).
- `package-format.md`/gpk `architecture: aarch64`; SDK manifest; `playos publish` arch;
  Store catalog + worker architecture matching; per-arch deltas (S132); docs/AGENTS/skills
  updates; Store/side-load rejects wrong-arch packages with a clear message.

### A4 — Store and game strategy (decision + 2–3 sprints, after A3)

- **ADR/gate:** ARM = **native ARM64 games only** (recommended) vs adding x86 translation
  (FEX-Emu/Box64) for the legacy catalog — measure performance/compatibility on A0 hardware
  first; translation is optional, disclosed and never a substitute for native SDK builds.
- Native: rebuild PlayOS samples/templates for arm64; Store OS/workers/tools; publishers
  upload per-arch; Store UI shows arch; cloud saves/accounts unchanged (PlayOSUniverse is
  arch-neutral).

### A5 — Devices and tiers (continuous after A1–A3)

- First: open-boot SBC/mini-PC (community/experimental) → Windows-on-Arm PCs (Snapdragon
  X2, RTX Spark) once Linux GPU support is usable → ARM handhelds only if a vendor opens
  boot (Snapdragon G3 handhelds in the SteamOS-on-Arm wave).
- Use S157 registry tiers with the new `arch` field and the S173 community programme;
  expect a long `community`/`experimental` phase — no Verified without evidence.
- Locked Android handhelds stay out: no UEFI, bootloader hacks per device, closed GPU stack.

### A6 — Ecosystem watch (continuous, quarterly)

- Track: SteamOS-on-Arm kernel/GPU enablement + Proton ARM64; Armada OS; mainline
  Adreno/X2 GPU support; Windows-on-Arm Linux support; ARM handheld PC launches, prices and
  OEM interest. Record a short watch log here and re-score `device-roadmap.md` §5.
- **Cheap pre-work today (no commitment):** keep `architecture` in manifests; keep gpk/
  catalog schemas extensible; avoid new x86-only assumptions (`#ifdef __x86_64__`, inline
  asm, EFI-only paths) in core code; note it in `06-conventions.md` when relevant.

## Effort and critical path

| Phase | Sprints | Depends on | Notes |
|---|---:|---|---|
| A0 Feasibility spike | 1–2 | owner approves board + time | go/no-go gate |
| A1 Contract + boot model | 2–3 | A0 | ADR + spec + arm64 defconfig |
| A2 Core runtime port | 4–6 | A1 | all C components + GPU/audio/power/firmware + CI |
| A3 SDK/toolchain/packaging | 3–4 | A1, parallel A2 | toolchain, SDK profiles, gpk/Store arch |
| A4 Store/game strategy | 1 + 2–3 | A3 | translation ADR + native ARM64 catalog |
| A5 Devices/tiers | continuous | A1–A3 | S157 + S173 rows with `arch` |
| A6 Watch | continuous | — | quarterly re-score |

**Total ≈ 15–25 sprints** before a credible ARM64 release — larger than the entire x86
device programme; no usable Store/games catalog without A3/A4. Critical path: toolchain →
kernel/DRM → init → compositor → shell → SDK → Store.

## Hardware and test environment

- Open-boot ARM board for A0 (Pi 5 ~€90–120 or RK3588 SBC ~€120–200) — buy once.
- ARM handheld: borrowed/unlocked Snapdragon unit running mainline — not required for A0.
- Windows-on-Arm PC (Snapdragon X2 laptop / RTX Spark) — A5 only; expensive → borrow/OEM.
- CI: QEMU aarch64 boot smoke; GitHub arm64 hosted runners (verify tier) or self-hosted.
- Evidence per board: boot log, GPU renderer string, FPS, suspend/resume, audio, input.

## Risks

| Risk | Mitigation |
|---|---|
| GPU/firmware openness (Adreno/Mali/X2) | pick Mesa-supported targets in A0; no closed-blob dependency; watch mainline |
| Boot diversity (many ARM devices lack UEFI) | ADR supports DT+U-Boot and arm64 EFI; no locked Android devices |
| Empty/split Store catalog | native-first; seed with PlayOS samples; translation optional and disclosed |
| Toolchain/Buildroot maintenance | reuse `br2-external` patterns; pin Buildroot/kernel/Mesa versions |
| Effort underestimated | A0 go/no-go; stage gates; no A2 before the A0 report |
| Vendor/NDA dependency | open hardware and community first; no NDA-only enablement |
| Opportunity cost vs x86 waves W0–W5 | do not start before a trigger fires; x86 roadmap first |
| Security parity (Landlock/seccomp arm64) | A1 verification task; run `test_security` on arm64 |

## Anti-patterns — what not to do

- Don't chase locked Android handhelds with bootloader hacks.
- Don't port the shell alone without SDK/Store (no games = no value).
- Don't fork the device-profile contract; extend v2 with `arch`/`soc`/`dt_compatible`.
- Don't assume EFI/x86-isms in new code; audit `__x86_64__`, inline asm, fixed paths.
- Don't start A2 before the A0 go decision; don't promise device support while phases are open.
- Don't treat x86 translation as a substitute for native ARM64 SDK builds.
- Don't target VR (Steam Frame) or 32-bit ARM.

## Start triggers (checklist)

- [ ] An ARM handheld PC with open boot (UEFI/ACPI or DT+U-Boot/mainline) ships in volume.
- [ ] SteamOS-on-Arm/Armada kernel+GPU enablement is stable and reusable (or mainline
      Adreno/Snapdragon X2 GPU support matures).
- [ ] A Store/SDK/OEM case exists (publisher demand or an OEM offer — S157/S173).
- [ ] The owner approves a 1–2 sprint A0 spike and a board budget (~€100–200).

## Related

- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/device-roadmap.md` (§2.3 ARM evaluation, §4/§5 device waves)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-157.md` (device registry/tiers), `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-173.md` (community porting programme)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/package-format.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/device-profiles.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/security-model.md`
- Local: [MODULES/device-profiles.md](MODULES/device-profiles.md), [STATUS.md](STATUS.md), [RECIPES/03-build-qemu-image.md](RECIPES/03-build-qemu-image.md)
