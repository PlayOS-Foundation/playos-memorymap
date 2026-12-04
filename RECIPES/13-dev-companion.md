# 13 — Use the dev companion (playos-devd)

> **trigger** "hot-swap the shell", "playos-dev", "why is devd not running?", "deploy over SSH" ·
> **last-verified** 2026-12-04 (service + CLI exercised on the Ally and in QEMU) · **danger** none;
> flashing is a different recipe

**Preconditions** — a **dev** image (production has no `playos-devd`), SSH reachable (USB-C
Ethernet is the reliable path), and the host has Python 3. `playos-dev` lives in
`playos-tools/tools/playos-dev/`.

**Steps**

```sh
cd /home/nikmes/playos/playos-tools/tools/playos-dev

# health, token and tunnel are automatic
python3 playos_dev.py --host <ally> doctor
python3 playos_dev.py --host <ally> status

# push a target shell + assets and hot-swap (verified SHA, lazy mounts, restart)
python3 playos_dev.py --host <ally> deploy \
  ../../../playos-refdistro/output/ally/target/usr/bin/playos-shell \
  --assets ../../../playos-refdistro/output/ally/target/usr/share/playos-shell/assets

python3 playos_dev.py --host <ally> shot --out /tmp/ally.png
python3 playos_dev.py --host <ally> logs shell -f
python3 playos_dev.py --host <ally> bench 6
python3 playos_dev.py --host <ally> rollback
```

If the device was reflashed and its SSH host key changed, pass the known-hosts file you use for
that device:

```sh
python3 playos_dev.py --host <ally> --ssh-known-hosts ~/.ssh/known_hosts doctor
```

**Success signal** — `doctor` shows the expected shell hash and bind mounts; `deploy` returns old
and new PIDs with `restarted:true`; `status` shows the new hash/PID; `shot` returns a new PNG whose
dimensions are 1920×1080; `bench` returns a non-zero FPS.

**Known failures**

- `ssh ... exit 255` / `unauthorized` — devd not running, wrong token, or a changed host key.
- `not_found` for hot-swap — push the binary/assets first; staging paths are relative to
  `/data/devd/`.
- `denied` on assets — the tar is not strict ustar, or contains a symlink/hardlink/device/`..`.
- `bench: no FPS line` — the shell is still starting; retry after a 5 s log line.
- **TCP accepts but no hello response** — devd is blocked on fd 0 (`/dev/console`) from a
  zero-initialized client slot; see G-038. The fixed binary initializes slots to -1.
- Production image — devd is intentionally absent; use a dev image.

**Evidence** — record the old/new PID, binary SHA, screenshot path/hash and the deploy result.
The device log is `/data/log/devd.log`; the service stderr is `/data/log/devd-stderr.log`.
