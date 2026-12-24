# 09 — Debug a black screen

> **trigger** "screen is black", "the game never shows", "UI disappeared after a transition" ·
> **last-verified** 2026-12-24 (checks derived from the compositor/gotcha entries) ·
> **danger** read-only

**Preconditions** — a device or QEMU session you can log from (`/data/log/`), and the
compositor's fps line enabled in the log.

**Steps — in this order, stop at the first hit**

```sh
# 1. Who is alive?
ps aux | grep -E "playos-(compositor|shell|overlay)"

# 2. Did the client ever present a frame? This line is the fastest truth signal:
#    "playos-compositor: fps shell=N game=M (commits/s) present zero-copy=X copied=Y"
grep -n "fps shell=" /data/log/compositor*.log | tail -5

# 3. Find the current boot boundary (logs append across restarts)
grep -n "entering main loop" /data/log/compositor*.log | tail -3

# 4. Is the compositor running the software path?
grep -nE "pixman|renderer|GL|EGL" /data/log/compositor*.log | tail -20

# 5. What did the game say before it died?
tail -50 /data/log/game-*.log
```

**Interpretation**

| Symptom in the log | Cause | Fix |
|---|---|---|
| `game=0` forever, game process gone | game died before its first commit; the session holds the old frame | fix the game; the first-frame rule means no buffer = no foreground |
| `game=0`, process alive | client has not committed — GL context or surface size wrong | check EGL/renderer errors, try `PLAYOS_BACKEND=headless` or `wayland` (`nested` is not recognized and silently means headless) |
| compositor on pixman, client is GL | **a GL client cannot run on the software compositor** | recovery must be a `wl_shm` client (`playos-recovery`); do not run games here |
| `copied=0 zero-copy=9`, image wrong colours | pixel format / `wl_shm` swap | LVGL is **BGR** in memory, raylib RGB888 is RGB; uploading 3 bytes into an RGBA texture hides the image |
| shell alive, nothing drawn | overlay shown but not committed, or a reserved-button intercept consumed the frame | check overlay visibility log + `G-` overlay entries |
| `present` never logs | compositor not in its main loop | look for a second backend creation or a NULL listener slot in the log |

**Success signal** — the fps line shows `game=M` with `M > 0` and `present` reports a
non-zero path (zero-copy or copied), and a screenshot shows the expected content.

**Known failures** — analog sticks produce ~65 evdev events/s at rest; a "busy" input log is not
the cause. An idle shell legitimately settles near 8 fps. `reboot` on this image does not reboot:
power-cycle instead of restarting the compositor (restarting it loses DRM master).

**Evidence** — quote the fps line and the boot boundary line, plus the screenshot path, in the
sprint doc or the `G-###` entry you add ([`10-add-gotcha.md`](10-add-gotcha.md)).
