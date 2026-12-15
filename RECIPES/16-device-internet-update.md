# 16 — Verify a remote update, tamper and rollback on the Ally

> **trigger** "update the Ally over the internet", "Check says cannot reach the update server",
> "test tamper/rollback", Sprint 23 acceptance on hardware ·
> **last-verified** 2026-12-15 (Sprint 23.4 T5, Ally on 0.3.4) ·
> **danger** applies updates and reboots; the rollback proof overwrites the inactive slot and
> needs two manual power cycles — keep the 0.3.4 USB image at hand

**Preconditions** — a dev image with SSH (recipes 05/13), a plausible clock (recipe 15), and
Wi-Fi or Ethernet. `/data/config/update-url` must be absent for the normal `dev-latest`
channel. The host serves any local test manifest over HTTP; the device must reach
`http://<host>:<port>` (plain HTTP requires `/data/config/allow-http-update`).

**Steps**

```sh
# 1. state: version, slots, and any URL override (the usual "cannot reach server" cause)
ssh root@<ally> 'cat /etc/playos/build-info; cat /EFI/playos/boot.json
  cat /data/config/update-url 2>/dev/null || echo "default dev-latest"'

# 2. on the shell: Settings -> System -> Check for Update
#    0.3.4 shows "up to date"; a newer channel shows "Update available <version>".
#    Download -> "Update ready" -> Apply -> Restart to Apply.

# 3. after reboot: the new version on the inactive slot
ssh root@<ally> 'cat /etc/playos/build-info; cat /EFI/playos/boot.json
  grep -E " / | /EFI " /proc/mounts; cat /EFI/playos/boot-slot'

# 4. tamper proof (signed manifest, wrong sha — checksum_mismatch, no Apply)
#    Build fixtures on the host (write-update-manifest.sh, zero bundle_sha256, re-sign),
#    serve over HTTP, then:
ssh root@<ally> 'printf "%s\n" "http://<host>:18080/playos-update.json" > /data/config/update-url
  : > /data/config/allow-http-update'
#    Check -> update_available -> Download -> shell logs
#    "async: update error (checksum_mismatch)"; /data/updates is empty.
ssh root@<ally> 'rm -f /data/config/update-url /data/config/allow-http-update'

# 5. rollback proof (real boot payload + broken rootfs whose /init exits 1)
#    Apply the signed bundle to the inactive slot, then let the 3-strike path run:
#    boot 1 and 2 hang (kernel panic) -> hold power ~10 s to power off, boot again.
#    Boot 3 hits the limit, marks the slot bad, flips the selector and reboots into 0.3.4.
ssh root@<ally> 'cat /EFI/playos/boot.json; cat /EFI/playos/boot-slot'
#    expect active_slot=b, slot_a health=bad boot_count=3, slot_b good, selector b.

# 6. repair the bad slot with a good bundle (host -> device, one reboot)
python3 <playos-tools>/tools/playos-dev/playos_dev.py --host <ally> \
  update /path/to/playos-dev-rog-ally-update.playosb --reboot
```

**Success signal** — after a normal update `PLAYOS_VERSION` and `boot.json.slot_<x>.version`
both show the new version, the active slot's health is `good`, `/EFI` is mounted, and Check
reports up to date. Tamper: `async: update error (checksum_mismatch)` and no file in
`/data/updates`. Rollback: the boot returns to the previous slot with the failed slot marked
`bad` and no USB recovery needed. Repair: both slots show the good version and `health:good`.

**Known failures**

- **“Cannot reach the update server”** — check `/data/config/update-url`: a leftover test URL
  (or a stopped test server) overrides `dev-latest`; remove it and the `allow-http-update`
  marker. Also check the route (`ip route`) and the clock (`playos-dev time status`).
- **`internal_error` on Apply** — `/EFI` is not mounted or `boot.json` is unreadable; init
  `91e9752`+ refuses before writing. Check `/proc/mounts` and that the rootfs contains `/EFI`.
- **SSH times out while beacons arrive** — a USB Ethernet dongle with no IP steals ARP for the
  Wi-Fi address; unplug it or reboot with it connected so `udhcpc` configures it.
- **`Connection refused` on port 22 just after boot** — dropbear is still starting; wait a few
  seconds. Host-key changes after a reinstall need `ssh-keygen -R <ally>`.
- **Never flash `dev-v0.3.3`** — its rootfs lacked `/EFI`; use `dev-v0.3.4` or later.

**Evidence** — record `build-info` before/after, `boot.json`/`boot-slot` before and after the
rollback, the init/shell log lines (`ApplyUpdate complete`, `async: update applied`,
`async: update error (checksum_mismatch)`), the bundle sha256, and the fact that no USB
recovery was needed.
