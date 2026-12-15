# 05 — Verify a change on the Ally

> **trigger** "is it actually on the device", sprint acceptance that names hardware ·
> **last-verified** 2026-12-15 (Sprint 21 profile paths + user picker) ·
> **danger** read-only on the device

**Preconditions** — the device runs an image whose **shell and init hashes match the build**
(dev image has SSH). You have the built `rootfs.squashfs` locally.

**Steps**

```sh
# 1. does the running binary match what you built, or is it a bind-mount?
ssh root@<ally> 'sha256sum /usr/bin/playos-shell /usr/bin/playos-init /init'
sha256sum playos-refdistro/output/ally/images/rootfs.squashfs   # extract the same files to compare
ssh root@<ally> 'mount | grep -E "bind|playos"'                 # expect zero bind-mounts

# 2. find this boot's log boundary (logs are append-only across restarts)
ssh root@<ally> 'grep -n "entering main loop" /data/log/compositor*.log | tail -3'

# 3. the behaviour you changed, then the session-level checks
ssh root@<ally> 'ps aux | grep -E "playos-(compositor|shell)"'
ssh root@<ally> 'cat /data/config/profiles.json'                 # active user (default = Player 1)
ssh root@<ally> 'ls -l /data/profiles/<player>/saves/<game-id>'   # uid 1001 for a game
ssh root@<ally> 'ls /data/profiles/<player>/screenshots | tail -3' # COMMAND = screenshot gesture
```

For sandbox changes, the log must show the manifest verify line and **none** of
`WARN: Landlock unsupported`, `WARN: Landlock setup failed`, `WARN: seccomp filter failed`.
A uid 1001 probe must get `EACCES` from `control.sock`, `compositor.sock` and `bridge.sock`.

**Success signal** — hashes match the build, zero bind-mounts, the new behaviour is visible in
the log **after** the boot boundary, and the session survives `kill -9` of each daemon under
supervision.

**Known failures**

- Hash mismatch → you are looking at an older image or a bind-mounted spike; re-flash (recipe 04)
  before drawing conclusions.
- Screenshots with red/blue swapped → `wl_shm` format not honoured (`0x34324258` = XBGR8888).
- Analog sticks drift: raw evdev traffic is ~65 events/s at rest. Only discrete input counts
  as activity, so an idle-looking log is not a bug.
- `reboot` on this image does not reboot (see `G-` entry in `08-gotchas.md`).

**Evidence** — record in the sprint doc: image commit, hash match yes/no, log line quoted,
screenshot filename, and the exact command you ran. "Verified on device" without these is not
evidence.
