# playos-refdistro — issues

> **scope** open defect ledger for `playos-refdistro`: severity, evidence, impact, status ·
> **last-verified** 2026-12-24 (RD-01/02/03 re-checked: still open) · **source of truth** `playos-refdistro/src/` and the review in
> [`CODE-REVIEW.md`](../../CODE-REVIEW.md) · **cost** ~1.5k tokens

Severity rubric:

- **Critical** — exploitable path escape, data loss, wrong disk selected, or a security boundary not enforced.
- **High** — user-visible hang, false success reported, leak on a live loop, ABI break.
- **Medium** — drift between copies with known divergence, warning flags missing on code that parses untrusted input, critical path untested.
- **Low** — style, docs, optional checks.

| ID | Sev | Issue | Evidence | Impact | Status |
|---|---|---|---|---|---|
| RD-01 | Critical | Parent-disk derived by stripping trailing digits, three hand-rolled copies; whole-disk names ending in a digit (`nvme0n1`) or partitions like `sda10` mis-resolve | `installer/main.c:358-367,407-416,927-940`; correct resolver `format.c:126-159` unused | wrong disk can be formatted | open |
| RD-02 | High | SSID bytes (rogue-AP-controlled) spliced raw into JSON and `SET_NETWORK`; no string escaping | `net/main.c:64-108,212`, `wpa_bridge.c:337` | SSID with `"` or `\` corrupts the frame/command → scan/connect breaks | open |
| RD-03 | Medium | `playos-net` builds without `-Wall -Wextra` — the daemon that parses untrusted Wi-Fi input compiles silent | `src/playos-net/CMakeLists.txt` | defects in the parsing path pass CI unnoticed | open |
| RD-04 | Medium | Device/IPC/JSON discovery copy-pasted between installer and overlay, already diverging | `installer/main.c:111-176`, `overlay/main.c:241-306` (`TEST_BIT`/`NBITS`, `is_ignored_block_dev`, `read_int_file` too) | every fix applied in two places; the two front-ends drift | open |
| RD-05 | Low | File-scope globals break the one-mutable-state rule | `installer/main.c:624`, `net/main.c:42`, `src/playos-overlay/osk.c:64,128`, `recovery/main.c:751` | state lives outside the per-program state struct, justification undocumented | open |
| RD-06 | Low | Hot-path `stbtt_GetCodepointBitmap` malloc per glyph/frame on the recovery render | `recovery/main.c:210` | sustained recovery-menu use stutters | open |
| RD-07 | Low | Hardcoded pixel arithmetic instead of screen fractions | `overlay/main.c:684-825` | overlay mis-scales on unusual resolutions | open |
| RD-08 | Low | Repo `AGENTS.md` stale (omits net/recovery/lvgl, wrong package count, systemd/OpenRC units) | `playos-refdistro/AGENTS.md:3-5,143` | onboarding reads the wrong scope | routed |

No row is `fixed` today; RD-08 is `routed` because its symptom is already recorded in
[`index.md`](index.md) "Traps and known gaps". All evidence stays in `path:line` form so a future
pass can re-verify it cheaply. New programs added since the review (`playos-devd`,
`playos-update-fetch`, `playos-boot`) have not been review-audited in this ledger.

## Dependency between issues

- RD-03 should land first — it is cheap and exposes the other defects at compile time.
- RD-01 and RD-04 are the same fix family (extract shared evdev/disk helpers, reuse `disk_name_of`)
  and should land together; RD-01 is the highest severity.
- RD-02 is independent (one JSON string-escaping helper applied to every untrusted byte before
  interpolation).

## Closing an issue

Change the code; add/adjust the host test (none are committed today, so the first fix should add
one); flip `Status` to `fixed` and bump `last-verified` to the verification date.
