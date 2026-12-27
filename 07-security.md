# 07 — Security model

> **scope** trust zones, game sandbox, IPC boundary, signing, public cloud deployment ·
> **last-verified** 2026-12-27 · **source of truth** `playos-spec/src/security-model.md` ·
> **implementation** `playos-init/src/security/`, `playos-compositor/src/text_input.c` ·
> **cost** ~1.5k tokens

## Trust zones

| Zone | Members | Trust |
|---|---|---|
| Trusted | `playos-init`, compositor, shell, overlay, `playos-net`, recovery, installer | root, full capabilities (component-level drop deferred) |
| Untrusted | games | `playos-game` 1001:1001, no capabilities, sandboxed |
| Untrusted input | anything a game or the network can influence: manifest fields, `game_id`, save/profile paths, Wi-Fi SSIDs | validate before use |

Games may use only the public `libplayos` API and the Wayland seat. Direct control sockets,
other games' data, and the DRM **primary** node are denied by OS enforcement, not convention:
games reach render nodes only.

## Game sandbox — applied in the child before `exec` (order matters)

```
1. prctl(PR_SET_NO_NEW_PRIVS, 1)        # no setuid / file-capability gain
2. Landlock default-deny allowlist      # while still root
3. capability drop + setgroups(3)       # {render, audio, input}
   + setgid(1001) + setuid(1001)        # hard-fails the launch (_exit(126))
4. seccomp-BPF deny-list                # after setuid, so it can deny setuid
5. chdir(game_dir) + exec
```

Landlock unsupported (kernel < 5.13) or a seccomp install failure **warns and continues**.
Do not weaken either further, and do not make the credential drop optional.

## Landlock allowlist (default-deny)

| Path | Access |
|---|---|
| `/data/games/<id>/` | read + list + execute |
| `/data/profiles/<profile>/saves/<id>/`, `cache/<id>/` | read/list/write/create/remove/truncate (profile parents `0755 root`, per-game leaf `0700 playos-game`; Sprint 21 active profile only) |
| `/tmp` | read/write/create/remove |
| `/run/playos/` | read + execute (Wayland socket path only) |
| `/lib`, `/usr/lib` | read + execute (musl loader, shared libs — games are dynamically linked) |
| `/dev/snd` | read + write (ALSA) |
| `/dev/input` | read (optional) |
| `/dev/dri` | read + write (**render node only**) |
| `/dev`, `/sys` | directory-level listable/readable (enumeration only) |
| `/dev/shm` | read/write/create/remove (`wl_shm` fallback) |
| `/etc/asound.conf`, `/etc` | single-file read; `/etc` read-only (ALSA `getgrnam("audio")` under musl reads `/etc/group`) |
| `/usr/share/alsa` | read + execute (ALSA config tree) |
| `/usr/share/vulkan/icd.d`, `/usr/share/glvnd` | read-only (Vulkan RADV ICD manifests; Mesa EGL vendor JSON — Sprint 55) |

Denied, notably: `/data/config`, other games' directories, `/proc`, `/dev/dri/card*`, and the
control sockets. `/dev`, `/sys`, `/dev/input` and `/dev/dri` are granted at directory level
only, not read-write.

## seccomp deny-list (default-allow, curated denies)

Denies privileged/credential syscalls: `mount`, `umount2`, `pivot_root`, `chroot`, `acct`,
`swapon`, `swapoff`, `quotactl`, module load, the `setuid`/`setgid` family, `capset`, `ptrace`,
`process_vm_*`, `reboot`, `kexec_*`, clock/time/domain setters, `iopl`/`ioperm`,
`personality`, `vhangup`, `mknod`, `unshare`, `setns`, `seccomp`, `bpf`, `perf_event_open`,
`userfaultfd`, keyring, `open_by_handle_at`, and `prctl(PR_SET_SECCOMP)` (argument-checked).

A syscall **allowlist** is deliberately deferred: games are dynamically linked and a
hand-maintained allowlist is too regression-prone for the MVP. Landlock is the path boundary;
seccomp blocks the privileged syscalls Landlock cannot reach.

## Input boundary

- The compositor consumes reserved buttons at the seat layer: SYSTEM =
  `BTN_MODE`/`KEY_PROG1`/`BTN_TRIGGER_HAPPY1`; QUICK_MENU = `KEY_PROG2`/`BTN_TRIGGER_HAPPY2`.
- Games **are** in the `input` group and `/dev/input` is readable, so the boundary is
  (a) `libplayos` bitmask stripping plus (b) the compositor intercept — not path denial.
  Any new reserved button must be stripped in both places.
- The ASUS EC device `0b05:1abe` is forced to `root:root 0600` by
  `99-playos-input.rules`, so `input` membership does not expose it.
- On the Ally the reserved buttons are **momentary pulses only**; tap semantics belong to the
  overlay, not to hold detection.

## Text input / OSK boundary (S17, ADR-0013)

Text entry does **not** use `zwp_text_input_v3` and the overlay surface is a stub: the
compositor brokers text through `playos_text_v1`, and the overlay renders the OSK. Trusted
clients only — a game cannot open a text session directly, and must go through `libplayos`.

## IPC boundary

- `/run/playos/control.sock` and `compositor.sock`: `root:playos-trusted`, `0660`.
- `SO_PEERCRED` check: accept gid 1000 or uid 0; reject everything else.
- `/run/playos/bridge.sock` (`playos-net`): same policy; a uid 1001 probe gets `EACCES`.
- Games run as 1001 with no `playos-trusted` membership, so they cannot connect at all.
- **Known gap:** the Wayland socket is `0666` by design (games must connect), and
  `playos_manager_v1` does **not** check peer credentials at bind — the first client to claim wins
  the shell/overlay role. `08-gotchas.md` `G-036` has the file references and the fix direction. Do
  not describe the Wayland role boundary as enforced until that check exists.

## Identity and groups (refdistro)

- `playos-game` uid/gid **1001** (`board/ally/users-table.txt`).
- The `/etc/group` overlay adds `playos-game:x:1001:` plus supplementary groups
  `audio:29`, `render:108`, `input:102`. ⚠️ The overlay **replaces** the generated file —
  edit the overlay, not the Buildroot users table, for memberships.
- `playos-trusted` is gid **1000** (trusted clients currently connect as uid 0).

## Signing

- **Manifests (warn-only):** `manifest.json.sig` is a raw 64-byte Ed25519 detached signature
  over `manifest.json`; the dev public key is embedded in
  `playos-init/src/security/game_key.h`. Invalid/missing signatures **warn and launch anyway** —
  never present this as a guarantee. Sign with `scripts/sign-manifest.sh`.
- **Updates (dev HMAC):** `.playosb` = `[PBS1][LE32 header][JSON][squashfs][LE32 sig][hex
  HMAC-SHA256]`, verified by `playos-init` before any partition write. Production key
  management (HSM) is post-MVP.
- **Secure Boot (foundations only):** target chain UEFI SB → `BOOTX64.EFI` → kernel →
  dm-verity/IMA rootfs → signed `.playosb`. Dev keys under `playos-refdistro/keys/dev/`
  (`efi-signing-key.pem`, `efi-signing-cert.pem`, `scripts/sign-efi.sh`).

## Public identity / cloud deployment (2026-12-27, Sprint 120)

`auth.playos.dev` runs on a single Hetzner Cloud CAX11 VPS (`playos-auth-01`,
`2.31.11.15`; Ubuntu 26.04.1, kernel `7.0.0-56`, Docker Compose stack
`/opt/playos-cloud/identity`): pinned Keycloak `26.8.4`, Postgres `16.16-alpine3.24`,
Caddy `2.11.9-alpine`, `accountd`, `leaderboardd`, `achievementd`, `web`, and
`marketplaced` serving `https://store.playos.dev` (S118: 100 GB Hetzner volume ext4 at
`/srv/marketplace` owned 65532, separate-mount guard; `playos_marketplace` DB; store
signing seed `identity/marketplace/store-key.sec` owned 65532 mode 600 and included in the
restic snapshot; public store key `iowa/PpxkcHy9mxvqGNwrDw4ca5Wix7wTx24vnLsyqo=`; signed
catalog + package downloads; publisher auth via the S120 `playos-publisher` client;
Hetzner Cloud Volumes have no snapshots/backups, so durability is DB/restic backups +
publisher re-upload + offsite package-blob sync when configured). Caddy exposes only the public sites with
the shared `(playos_security_headers)` snippet (HSTS/nosniff/XFO/no-referrer/
Permissions-Policy, `Server` suppressed, Keycloak realm CSP preserved) and returns 404
for `/admin`, `/admin/*`, `/realms/master`, `/realms/master/*`; Keycloak's management
listener is loopback-only; SSH is key-only (no password/X11/agent forwarding,
`AllowTcpForwarding local` for the admin tunnel, 3 tries/30 s/300 s) persisted in
cloud-init; UFW IPv4+IPv6 allows only 22/80/443; fail2ban guards SSH; containers run
`no-new-privileges`, `cap_drop: ALL` (+ minimal tested adds), read-only rootfs/tmpfs
except Keycloak's documented Quarkus auto-build exception, limits, healthchecks and
log rotation; Go images + marketplace run uid 65532. Secrets live only in the mode-600
`.env` on the VPS; admin automation uses the master `playos-automation` service-account
client (`client_credentials`, `kc-admin-api` scope, lightweight admin token) with
`KC_AUTOMATION_*`; the dedicated admin has `CONFIGURE_TOTP` (operator enrollment
pending), `admin-cli` direct grants are disabled, master + `playos` realms have
brute-force/password policy `length(12)` and audit events enabled, and `playos-device`
keeps the password grant required by the S25 daemon. Backups: nightly SQL dumps +
encrypted restic snapshot (current dumps + `.env` + S118 store key; local encrypted repo
unless `PLAYOS_BACKUP_OFFSITE_REPOSITORY` is set) with `restore-drill.sh`; SMTP email
verification/password reset is `SMTP_*`-gated and disabled until real credentials are
configured. Read-only gate: `identity/scripts/security-audit.sh` (`--static` in CI; full
run on the VPS reported 0 failures / 3 warnings: documented Keycloak rootfs exception +
operator-gated SMTP and offsite restic destination; `playos-admin` TOTP enrollment and
the Hetzner Cloud Firewall check were completed by the operator 2026-12-27) and now also checks the
marketplace routes/headers/TLS, the `/srv/marketplace` mount/owner/usage and the store-key
snapshot; `identity/scripts/marketplace-smoke.sh` covers the public store surface.
Runbook: `playos-cloud/docs/security-hardening.md` and `docs/identity-vps-deploy.md`.
