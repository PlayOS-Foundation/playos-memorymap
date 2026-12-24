# 03 — Repositories

> **scope** the 14 repositories and which one owns what ·
> **last-verified** 2026-12-24 (roles from code + each repo's README/AGENTS) ·
> **source of truth** `playos-spec/src/architecture.md`, `playos-refdistro/versions.lock` ·
> **cost** ~1k tokens

All repos are independent git repositories on `main`. There is no root repository; the
workspace root is a directory of checkouts.

| Repo | Owns | Key paths | `AGENTS.md` |
|---|---|---|---|
| **playos-spec** | source of truth: architecture, contracts, ADRs, sprints | `src/`, `src/sprints/`, `src/adr/`, `schemas/` | yes |
| **playos-init** | PID 1: mounts, boot slots, IPC server, supervision, recovery trigger, updates, game sandbox | `src/main.c`, `mount.c`, `boot_slot.c`, `supervisor.c`, `ipc_handler.c`, `security/`, `ipc/` | **no** → `06-conventions.md` |
| **playos-compositor** | wlroots Wayland compositor, DRM/KMS, seat input, foreground state machine, reserved buttons, OSK broker | `src/main.c`, `compositor.c`, `state_machine.c`, `drm_backend.c`, `renderer_gbm_egl.c`, `gpu_discovery.c`, `text_input.c` | yes (stale) |
| **playos-shell** | controller-first UI: OpenXMB (PS5) screens + classic screens on raylib | `src/main.c`, `screen_*.c`, `input.c`, `shell_hud.c`, `external/raylib/` | yes |
| **playos-platform-api** | public game API `libplayos` — the only API games may use | `include/playos/*.h`, `src/playos_*.c`, `src/backends/` | yes (stale status line) |
| **playos-runtime** | canonical private Wayland XML + trusted control-socket client `libplayos-trusted` | `protocols/playos-v1.xml`, `src/trusted_control.c` | yes (stale) |
| **playos-refdistro** | Buildroot `br2-external`, defconfigs, kernel configs, packages, image/flash/update scripts, `versions.lock` | `Makefile`, `br2-external/`, `scripts/`, `src/`, `keys/dev/` | yes (stale target list) |
| **playos-samples** | 19 reference games/apps, incl. `sdk-reference`, `osk-demo`, `touch-demo`, `gl-wsi-demo`, `vulkan-wsi-demo`, `metracker`, `galaga-psp` | `<sample>/src/main.c`, `<sample>/manifest.json` | yes (stale: says none exist) |
| **playos-tools** | SDK (musl toolchain, headers, libs, pkg-config, build profiles) + small tools | `sdk/`, `sdk/scripts/`, `tools/sync-playos-protocol.sh`, `docs/sdk.md` | yes |
| **playos-memorymap** | this map | `AGENTS.md`, `STATUS.md`, `RECIPES/` | **this file** |
| **playos-reference-devices** | hardware bring-up notes per device | `asus-ultrabook/`, `rog-ally/`, `generic-desktop/` | yes |
| **playos-cloud** | self-hostable cloud services — S27 identity reference stack (Keycloak/PostgreSQL/Caddy) in `identity/` + S25 account service (`cmd/accountd`, `internal/`, OpenAPI, migrations) and on-device `daemon/` (`playos-account`); other services remain spec/scaffolding | `identity/`, `cmd/`, `internal/`, `daemon/`, `api/`, `tests/`, `docs/` | no |
| **playos-marketplace** | store/marketplace — spec/scaffolding | docs | yes |
| **playos-foundation** | website, governance, branding | `site/` | yes |

**Not a repository:** `playos-overlay`, `playos-installer`, `playos-recovery`, `playos-net`,
`playos-lvgl`, `playos-raylib` live under `playos-refdistro/src/` as real committed source.
The other component entries there (`playos-init`, `playos-compositor`, `playos-runtime`,
`playos-platform-api`, `playos-shell`, `playos-samples`) are **symlinks** to the sibling repos —
editing the sibling edits the build input.

## Dependency flow

```
playos-spec ──(specs)─────────────────────▶ every repo
playos-platform-api ──(libplayos)─────────▶ playos-shell, playos-samples, games
playos-runtime ──(XML + libplayos-trusted)▶ compositor, shell, overlay, recovery, installer
playos-init, compositor, shell, overlay, platform-api, raylib, samples, net, recovery,
    installer, lvgl ──────────────────────▶ playos-refdistro (the image)
```

`playos-refdistro/src/*` symlinks mean `make setup` skips cloning when the path exists: the
workspace builds the working tree, while `versions.lock` remains the contract for fresh clones
and CI. `playos-runtime`'s host build reads its IPC sources through
`playos-refdistro/src/playos-init/ipc/`, so that tree must exist first.

## Two shared wire contracts

1. `playos-init/ipc/` — canonical IPC C framing/client/server.
2. `playos-runtime/protocols/playos-v1.xml` — canonical Wayland protocol.

Every other copy is a mirror. After changing either, run the sync tool and `--check`; never
hand-edit a mirror ([`ADRS.md`](ADRS.md) ADR-0002, root `AGENTS.md`).

## Which repo for what

Use the routing table in [`AGENTS.md`](AGENTS.md#2-route-by-task) — it is the maintained one.
Quick sanity check: boot/init/sandbox → `playos-init`; rendering/input intercept → compositor;
UI → shell; game API → platform-api; image/kernel/defconfig → refdistro; "what should it do" →
spec.
