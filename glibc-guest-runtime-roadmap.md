# glibc guest runtime — roadmap

> **scope** how PlayOS runs dynamically linked glibc x86_64 games/apps as sandboxed guests while the system stays musl-only: architecture, phases G0–G6, effort, gates, risks ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/Sprint-174.md` (`https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-174.md`), `playos-spec/src/compat-runtime.md` (written in S174-T2), `playos-spec/src/security-model.md` §7, `game-window-contract.md`, `package-format.md`, ADR-0003 + ADR-0028 ·
> **cost** ~2.6k tokens

## Owner decision (2027-01-02)

PlayOS stays **clean of glibc** — musl remains the only system libc, and no PlayOS
component (init, compositor, shell, overlay, runtime, platform-api, net, recovery,
installer) links glibc. glibc binaries/apps are supported **only as sandboxed guests**,
delivered via **SDK + distribution package**:

- a signed **distribution runtime package** (`gpk` type `runtime`, id
  `com.playos.runtime.glibc-2.4x`) installed root-owned under `/data/runtimes/<id>/<ver>/`,
  never embedded in the rootfs;
- an **SDK `device-glibc` profile** to build playable/shippable glibc apps;
- each guest runs inside the existing PlayOS session: **compositor xdg-shell/EGL/Vulkan,
  overlay, OSK, SYSTEM/QUICK reserved buttons, first-frame rule, background/SUSPEND/
  TERMINATE, and the Landlock/seccomp/uid sandbox all remain in place**.

ADR-0003 is preserved; **ADR-0028** defines this sole exception. `catalog-v1` stays
byte-unchanged (metadata via `meta.json`/`apps/{id}` + gpk header).

## Why it is a guest runtime, not a system libc change

- Rootfs is musl-only (`BR2_TOOLCHAIN_BUILDROOT_MUSL`, ADR-0003, `architecture.md` §14);
  there is no `/lib64/ld-linux-x86-64.so.2`, `libc.so.6`, `libstdc++` or `/etc/ld.so.cache`.
- `playos-init` spawns bare `execl(exe_path)` with a fixed env (no `HOME`/`XDG_*`); a glibc
  binary dies at the kernel `PT_INTERP` lookup and has no glibc libs.
- The sandbox is generic: Landlock allowlist + seccomp deny-list + uid 1001; glibc syscalls
  (`rseq`, `membarrier`, `statx`, `clone3`, `futex`, `prlimit64`, `getrandom`, `fork`/`exec`)
  pass; `unshare`/`setns`/`ptrace`/`userfaultfd`/`personality` stay denied.
- Presentation is friendly: the game-window contract needs only Wayland `wl_compositor` +
  `xdg_wm_base` + EGL/Vulkan; the compositor assigns the game role to an unclaimed toplevel
  and runs first-frame/overlay/lifecycle — no libplayos needed for display.
- Leverage: S135 desktop-session already builds the shell/compositor/game against host glibc
  (source-level glibc compatibility proven); the SDK `desktop` profile is host glibc only.

## Architecture at a glance

| Piece | What |
|---|---|
| **Runtime package** | Signed `gpk` `type: runtime` (new allowed type; distribution key only; publishers rejected) → `/data/runtimes/<id>/<ver>/` (root:root 0755, RO for guests), installed/verified/removed by `playos-store-worker` (Ed25519 + merkle). Contents: glibc loader+libc (2.34+ unified), libstdc++/libgcc, glibc `libplayos` + PlayOS SDL2/SDL3, libasound, libwayland-client/-egl, libdrm, libudev, libxkbcommon, Mesa EGL/GLES/GL/Vulkan+RADV, fontconfig/freetype/harfbuzz, zlib/libpng, minimal `/etc` (ld.so.cache, nsswitch, passwd/group, asound.conf, fonts.conf), notices/licences/source offer |
| **Build** | `playos-refdistro` separate glibc Buildroot output (`playos_glibc_runtime_defconfig` → `output/glibc-runtime`); `scripts/build-glibc-runtime.sh` packs a deterministic signed runtime gpk (size budget); `export-sdk.sh` exports the matching glibc toolchain/sysroot to `sdk/glibc/` |
| **Launch (compat root)** | Manifest `runtime` triggers, in the root child before Landlock: `unshare(CLONE_NEWNS)` → tmpfs root + bind map → `pivot_root`/`chroot` → Landlock (compat-root paths) → cred drop → seccomp → `chdir` → `execl` (PT_INTERP resolves inside). Testable plan builder like `playos_landlock_paths`; missing/mismatched runtime fails cleanly |
| **Compat root layout** | RO: runtime `/lib`,`/lib64`,`/usr/lib`, `/usr/share/{alsa,fonts,zoneinfo,vulkan,glvnd,xkb}`, runtime `/etc`, `/bin/sh` (trusted musl busybox), app `/data/games/<id>`. RW: profile `saves`/`cache`, new `home/<id>` (HOME/XDG), `/tmp`, `/dev/shm`. Binds: `/dev/{snd,input,dri}`, Wayland socket `/run/playos/playos-0`, the `/data/...` paths at their original absolute paths. **Not mounted:** `/proc`, `/sys`, host `/etc`, other `/data` trees |
| **Env** | existing `PLAYOS_*` + lifecycle/account fds, plus `HOME`, `XDG_{CONFIG,DATA,STATE,CACHE}_HOME`, `LANG=C.UTF-8`, `TMPDIR=/tmp` |
| **Metadata** | manifest optional `"runtime": "glibc-2.4x"`; gpk header optional `runtime`; `meta.json`/`apps/{id}` expose `runtime`; **`catalog-v1` unchanged**; `playos validate/publish` reads ELF `PT_INTERP` (`ld-linux-x86-64.so.2` ⇒ runtime; `ld-musl-x86_64.so.1` ⇒ none) and blocks mismatches (also fixes TOOLS-01/05) |
| **SDK** | `playos build --profile device-glibc` (or `--libc glibc`), templates stay musl by default, `samples/glibc-reference` (SDL3 Wayland), docs + `playos` skill |
| **Store / shell** | App metadata declares `runtime`; client/worker auto-provisions the runtime package (download → verify → `/data/runtimes/`), progress + offline error, refcount uninstall; Library/Game Detail “Requires glibc runtime” badge; runtime entries hidden from browse/Library |
| **Session integration** | presentation = xdg-shell/EGL/Vulkan; first-frame, overlay/OSK, SYSTEM/QUICK (compositor seat), `BACKGROUND`→SIGSTOP, `TERMINATE`→SIGTERM/SIGKILL, `SUSPEND`/`RESUME` unchanged. Lifecycle optional for guests (glibc `libplayos` reads the fd; ignore → signal fallback). Controller/haptics via glibc `libplayos`/SDL3 shim; raw-evdev apps work with a documented reserved-button caveat (community/experimental) |

**Out of scope (V1, G6 follow-ups):** X11/Xwayland, Qt/GTK toolkits, AppImage/FUSE,
Flatpak/Snap/bubblewrap, Steam/Proton, 32-bit multilib, `/proc` trait.

## Phases and effort

| Phase | What | Sprint task | Effort |
|---|---|---|---:|
| **G0** ADR + contracts | ADR-0028; `compat-runtime.md` contract; security-model/architecture/game-window-contract/package-format/manifest schema edits; Lane X registration; operator scope/signing decision | S174-T1, T2 | 1.5–2 days |
| **G1** Runtime build + package | glibc runtime Buildroot output; `build-glibc-runtime.sh` (sysroot → signed gpk); glibc `libplayos` + SDL3; SDK glibc export; licences/legal-info | S174-T3 | 3–4 days |
| **G2** Init compat root | manifest `runtime`, plan builder, `unshare`/tmpfs/binds/`pivot_root`, env + `home/`, Landlock runtime rules, seccomp audit, failure paths, `test_security` cases | S174-T4 | 2–3 days |
| **G3** SDK profile | `device-glibc` build, `PT_INTERP` libc detection in validate/publish, `pkg` `type: runtime`, templates/default musl, docs/skill | S174-T5 | 2–3 days |
| **G4** Store distribution | gpk `type: runtime`, meta/apps `runtime`, publisher allowlist, worker install/verify/refcount, auto-provision, shell badge, tests (catalog v1 untouched) | S174-T6, T7 | 3.5–5 days |
| **G5** Sample + evidence + docs | `samples/glibc-reference`, docs/licences/skills, QEMU + ROG Ally evidence (first frame, overlay/OSK, reserved buttons, background/terminate, audio, input, security negatives), close-out | S174-T8, T9, T10, T11 | 3.5–4.5 days |
| **G6** Follow-ups (separate sprints/ADRs) | Xwayland/X11 (5–8 sprints), Qt/GTK runtime (4–8), AppImage extract tool, `/proc` trait, catalog-v2 (separate decision), Proton/Steam/32-bit (separate ADR, likely never) | future | — |

**Total ≈ 15–20 dev-days ≈ 12–18 sprints sequentially** (parallel: G1/G2/G3/G4; critical
path G1 runtime → G2 init → G5 evidence). Operator gates: ADR-0028, runtime signing-key
policy, Wayland-only V1, Store-package delivery (all in S174-T1; coding can start on T2–T4).

## Security invariants

- Sandbox order unchanged: `no_new_privs` → (root) mount-ns/compat root → Landlock →
  creds drop (uid/gid 1001, groups audio/render/input) → seccomp → chdir → exec.
- Guest sees no host rootfs: no `/proc`, no `/sys`, no host `/etc`, no other games/profiles,
  no `/data/config|log`, no control/compositor sockets; DRM primary stays denied by group.
- Runtime dirs root-owned RO; no setuid binaries in the runtime; `unshare`/`setns`/`ptrace`/
  `userfaultfd`/`personality` stay denied for guests (init creates the namespace).
- No glibc-linked PlayOS component; rootfs stays glibc-free; `catalog-v1` byte-unchanged.
- Reserved buttons are masked only on the SDK glibc `libplayos`/SDL3 path; raw-evdev guests
  are documented as community/experimental.

## Risks

| Risk | Mitigation |
|---|---|
| Compat root/mount-ns weakens or breaks the sandbox | testable plan builder, Landlock after pivot, `test_security` negatives, QEMU/device evidence |
| No `/proc` breaks some apps | documented v1 limit; `/proc` trait later; sample avoids it; support notes |
| Raw-evdev reserved-button bypass | SDK shim; community caveat; no masking promise |
| glibc version symbol mismatch | pinned runtime id in manifest, publish-time validation, install-time clear error |
| Runtime size/image bloat | Store package, not rootfs; size budget check; dev preinstall optional |
| `catalog-v1`/publisher trust | catalog unchanged; runtime metadata in unsigned meta/apps; `type: runtime` distribution-key only |
| Licensing (LGPL/GPL-with-exception) | notices + licence texts + source offer in package; S154 checks + legal-info |
| Scope creep (Xwayland/Qt/Steam) | locked out of V1 (AC10 scope guard); separate ADRs/sprints |
| Multi-repo coordination | task order/parallel lanes, `git status` per repo first, additive changes |
| New traps (compat-root mount details, PT_INTERP detection) | add `G-###` gotchas via [RECIPES/10-add-gotcha.md](RECIPES/10-add-gotcha.md) when discovered |

## Related

- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-174.md` (roadmap as an implementation sprint S174)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/security-model.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/game-window-contract.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/package-format.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/adr/ADR-0003-libc-choice.md`
- Local: [STATUS.md](STATUS.md), [MODULES/init/architecture.md](MODULES/init/architecture.md), [MODULES/refdistro/architecture.md](MODULES/refdistro/architecture.md), [MODULES/sdk/index.md](MODULES/sdk/index.md)
