# 01 — PlayOS overview

> **scope** what the system is, hardware targets, glossary · **last-verified** 2026-12-24 ·
> **source of truth** `playos-spec/src/architecture.md` · **cost** ~1k tokens

PlayOS is a minimal, console-style operating system for gaming handhelds. It boots straight
into a controller-first game library — no desktop, no package manager, no general-purpose user
accounts. Games are unprivileged, sandboxed processes; the OS is a read-only, A/B-updatable
image.

## Design pillars

1. **Single-purpose console OS** — boot to games, controller-only UI.
2. **Trusted platform / untrusted games** — Landlock + seccomp + `NO_NEW_PRIVS`, uid 1001.
3. **Small, auditable core** — C99, static musl PID 1, Buildroot base.
4. **Spec-driven** — every feature starts as a sprint doc; code follows the spec.

## Hardware targets

| Target | Use | Defconfig |
|---|---|---|
| ASUS ROG Ally (2023) | primary product — Ryzen Z1 Extreme, AMDGPU, ALC294, MT7922 Wi-Fi | `playos_ally_defconfig`, `playos_ally_production_defconfig` |
| QEMU x86_64 + OVMF | development and CI | `playos_qemu_x86_64_defconfig` |
| Intel PC | portability target (validated on a ZenBook UX530) | `playos_intel_pc_defconfig` |
| SDK emulator | minimal image that boots a device build | `playos_emulator_defconfig` |

There is **no separate installer image**: the live USB installs itself (ADR-0010).

## Glossary

| Term | Meaning |
|---|---|
| **refdistro** | `playos-refdistro` — the Buildroot-based OS image build |
| **br2-external** | Buildroot external tree used by refdistro |
| **playos-init** | static musl PID 1: mounts, boot slots, IPC server, supervision, updates, sandbox |
| **libplayos** | the only public API games may use (`playos-platform-api`) |
| **compositor** | wlroots 0.20 Wayland compositor (`playos-compositor`) |
| **shell** | the launcher UI (`playos-shell`): raylib OpenXMB + classic screens (LVGL is overlay-only) |
| **overlay** | trusted in-game UI (pause menu, brightness, power, OSK rendering) |
| **playos-net** | trusted Wi-Fi bridge; `wpa_supplicant` + `dhcpcd`, no D-Bus (ADR-0012) |
| **recovery** | GL-free `wl_shm` recovery client (`playos-recovery`), shell-independent |
| **OSK** | on-screen keyboard, rendered by the overlay, driven by `playos_text_v1` |
| **.playosb** | signed A/B update bundle (dev HMAC today) |
| **ESP** | EFI System Partition: `boot.json` + A/B kernels |
| **playos-data** | persistent ext4 partition mounted at `/data` |
| **.gpk** | post-MVP content package format (spec only) |

## Repositories

14 independent git repositories, all on `main`; most carry their own `AGENTS.md`. See
[`03-repositories.md`](03-repositories.md) for the map, [`ADRS.md`](ADRS.md) for the decisions
that constrain how they fit together.

## Current state

Do not read a state paragraph — read [`STATUS.md`](STATUS.md). It is the only current-state
document; this file describes the system, not its progress.
