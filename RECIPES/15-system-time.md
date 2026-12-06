# 15 — Check and set the system clock on a device

> **trigger** "the clock is wrong", TLS says a certificate is not yet valid or expired, the
> status-bar clock is missing, or you are verifying Sprint 47 ·
> **last-verified** 2026-12-06 (Sprint 47 specification; the procedure is valid before it) ·
> **danger** read-only, except the manual set step which changes device state

**Preconditions** — dev image with SSH (recipe 05), or the shell on a production image.
Know the real date: `date -u` on the host.

**Steps**

```sh
# 1. what does the device think, and where did it come from?
ssh root@<ally> 'date -u; cat /proc/uptime; ls -l /dev/rtc0 2>&1; cat /run/playos/time/status 2>&1'

# 2. is there an RTC at all? (before Sprint 47: no)
ssh root@<ally> 'dmesg | grep -i rtc; hwclock -r 2>&1'

# 3. is the floor file present and sane? (Sprint 47+)
ssh root@<ally> 'cat /data/system/clock 2>&1; stat -c %y /data/system/clock 2>&1'

# 3b. the display zone (Sprint 49): stored in the settings file, not in init
ssh root@<ally> 'grep -o "\"time_zone\":\"[^\"]*\"" /data/config/settings.json'

# 4. force a sync (Sprint 47+); playos-dev is the CLI, playos-devd the daemon
ssh root@<ally> 'playos-dev time sync && playos-dev time status'

# 5. set it by hand when NTP is unreachable (Sprint 47+)
ssh root@<ally> "playos-dev time set $(date -u +%s)"
```

Before Sprint 47 lands, the only way to set the clock is `date -u -s @<epoch>` over SSH — and it
is lost on the next reboot because nothing persists it (no floor file, and the kernel does not
rewrite the CMOS without NTP discipline).

**Success signal** — `date -u` is within 2 s of the host; `/run/playos/time/status` reports
`"synced":true,"source":"ntp"` after a network sync, or `source:"floor"`/`"manual"` with a
plausible year and a truthful `synced` value. Reboot and expect the value to persist within
60 s (RTC or floor).

**Known failures**

- The clock is right but the displayed time is an hour off → the **zone**, not the clock. Check
  `time_zone` in `/data/config/settings.json`; `date -u` on the device is the source of truth and
  is always UTC (ADR-0019).

- `/dev/rtc0` missing and `dmesg` has no RTC line → `CONFIG_RTC_CLASS` is off. That is
  deliberate and harmless: the x86 platform clock still seeds time at boot and corrects it on
  resume. Do **not** enable the class driver to "fix" a wrong clock — the wrong value comes from
  the firmware, and fixing it is Sprint 47's job. Before Sprint 47, a corrected clock is lost on
  reboot because a `settimeofday` step does not rewrite the CMOS.
- The clock is right at boot but hours behind after a suspend → that is *not* expected; the
  kernel steps the clock from the persistent clock on resume. If you see it, capture `dmesg | grep
  -i time` and treat it as a regression, not as G-039.
- `date` missing, or `hwclock`/`ntpd` present → the rootfs busybox config names only a few
  options; everything else takes busybox's `default y` (`coreutils/Config.in`, `networking/`,
  `util-linux/`). Sprint 47 pins `date=y`, `NTPD=n`, `HWCLOCK=n`; if you see otherwise, the
  package was not rebuilt — run `busybox-rebuild` and check `busybox --list` inside the squashfs.
- `date` plausible but `"synced":false` → you are reading the floor file, not a verified time.
  Do not treat it as authoritative in a test result.
- `date` correct but HTTPS still fails → check `ca-certificates` and the URL, not the clock.
- A clock that is right at boot and hours behind after a suspend → sleep time was not accounted
  for; that is the missing RTC again, not the network.
- `playos-dev time` missing → the devd or CLI on the device predates Sprint 47; deploy both
  (`playos-dev deploy --all`) or use
  the manual `date` set above.

**Evidence** — record `date -u` output, the status JSON, `ls -l /dev/rtc0`, and the value
after a reboot. "The time looked right" is not evidence.
