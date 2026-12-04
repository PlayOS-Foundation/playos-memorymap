# 04 — Build and flash ROG Ally media

> **trigger** "flash the device", "put it on the Ally" ·
> **last-verified** 2026-12-04 (targets read from the Makefile; CI triggers from `.github/workflows/`) ·
> **danger** **DESTRUCTIVE** — overwrites a removable disk. Requires explicit human
> authorization per device and `sudo`.

**Preconditions**

- A human has named the target device and authorized the write this session.
- Toolchain host deps installed (`make setup` ran at least once), ~25 GB free.
- You can identify the stick unambiguously (`lsblk -o NAME,SIZE,MODEL,TRAN`); never trust a
  label, and never derive a parent disk by stripping a trailing digit.

**Steps**

```sh
cd /home/nikmes/playos/playos-refdistro

# dev image: SSH (Dropbear), debug tools, install payload
make ally-build                 # ~40 min first time
make ally-dev-usb-image         # dev live+installer GPT image
sudo make ally-dev-flash        # prompts for the target device

# production image: no SSH, no debug artifacts
make ally-production-build
make ally-prod-usb-image
sudo make ally-prod-flash
```

`ally-usb-image` / `ally-flash` are legacy aliases kept for old notes; prefer the
`-dev-`/`-prod-` pair. The same USB boots **live** and installs to the internal disk through
Settings → Install PlayOS (ADR-0010).

CI image builds are manual-only; tagged releases (`v*`, `dev-v*`) are the only automatic
builds. The local targets above are unchanged
([`12-tag-driven-release.md`](12-tag-driven-release.md)).

**Success signal**

- The image script reports partition layout with `ESP`, `playos-a`, `playos-b`, `misc`,
  `playos-data` and a non-zero squashfs size.
- On first boot the device reaches the shell; `boot.json` names the active slot.

**Known failures**

- The prompt lists several disks: **stop**. Re-run `lsblk` and pass the device explicitly.
- Install succeeds but the device boots the **old** kernel: the A/B payload carries rootfs
  only (open follow-up in `STATUS.md`); re-flash from a current image.
- `wipefs` on reinstall was historically unreliable — the installer now releases mounts
  itself, but the symptom has not been re-tested (see `STATUS.md`).

**Evidence** — after flashing record: the git commit baked into the image, the first-boot
shell timestamp, and `/data/log/*` boot boundary. Then run
[`05-verify-on-ally.md`](05-verify-on-ally.md) — flashing is not verification.
