# STATUS

> **scope** the only current-state document in this map ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/roadmap.md`, `playos-refdistro/versions.lock`, repo HEADs ·
>
> States: `done` · `progress` · `spec` (specified, no code) · `parked` (code done, verification open).
> Evidence: `device` (ROG Ally) · `qemu` · `zenbook` · `host` (ctest) · `none`.
> **cost** ~3.9k tokens · archived detail: [STATUS-ARCHIVE-1.md](STATUS-ARCHIVE-1.md), [STATUS-ARCHIVE-2.md](STATUS-ARCHIVE-2.md), [STATUS-ARCHIVE-3.md](STATUS-ARCHIVE-3.md), [STATUS-ARCHIVE-4.md](STATUS-ARCHIVE-4.md), [STATUS-ARCHIVE-5.md](STATUS-ARCHIVE-5.md), [parked checks](STATUS-ARCHIVE-PARKED.md), [pins](STATUS-ARCHIVE-PINS.md), [notes](STATUS-ARCHIVE-NOTES.md)

## Tracks at a glance

| Range | Track / area | State | Detail |
|---|---|---|---|
| 0–23 | Platform MVP: boot, init, compositor, shell, storage, lifecycle, power, updates, installer, A/B, profiles | done | archive |
| 24–45 | Device Store client, dev companion/device-farm, cloud services, shell UX, profiles, screenshot/colour polish | done (parked device checks) | archive |
| 46–103 | Boot manager, internet updates, web/cloud hardening, shell modernization, device profiles, SDL3/port, cloud services, SDK host tooling, DRM panic, Bluetooth, settings hub/icon pack | done | archive |
| 104–140 | Shell modernization, web/cloud (S117–S140), microSD (S140 host+QEMU+Ally), agent-native SDK, recipes/acceptance, cloud saves/desktop session, device profiles | done | archive |
| 141–158 | Lane R public web (S141–S150, S158) + S154 licensing + S150/S158 delivery | done 2027-01-02 | archive |
| 151–157, 172–173 | Operator/legal-gated Lanes S/T/U (email/social footprint, legal entity/funding, device certification + contributor porting programme) | 154 done 2027-01-02; rest specified — implementation-ready, operator/legal-gated | `playos-spec/src/sprints/roadmap.md` |
| 174 | Guest glibc compatibility runtime (Lane X) | specified — implementation-ready, operator-gated (ADR-0028/signing/scope) | [glibc-guest-runtime-roadmap.md](glibc-guest-runtime-roadmap.md), spec Sprint-174 |
| 175 | Marketplace storefront maturity (Lane Z: live metadata rollout, app-kind taxonomy, tags/age_rating/requirements) | specified — implementation-ready; live rollout operator-gated | spec Sprint-175 |
| 176 | Account gating, terms consent and email preferences (Lane S: Part A Early Bird/pre-launch gate shipped; Part B consent ledger, Terms/Privacy acceptance, `/account` preferences, double opt-in/unsubscribe) | Part A done 2027-01-02; Part B specified — implementation-ready; operator/legal-gated (S155 wording/counsel, S151→S153 email) | spec Sprint-176 |
| 177 | Store-hosted screenshot media (Lane Z: publisher media uploads, `/media/<app>/<name>` serving, migration 0008 media audit kinds, BFF proxy + console upload control) | done 2027-01-02 (live; Creepers Crawl 8 screenshots uploaded; follow-ups: icon ETag/no-cache, portal meta icon + stale-handoff revalidation, idempotent audit migrations, app id renamed `com.playos.sample-jungle-cave` → `com.playos.creepers-crawl`) | spec Sprint-177, `playos-marketplace` `docs/publisher-media.md` |
| 178–181 | PlayOSUniverse public web front + playos.dev IA (Lane AA: public read APIs + privacy model, `/account` + `/u/<handle>` profiles, Store app-page Leaderboards/Trophies sections, playos.dev grouped nav + `universe.html`) | specified 2027-01-02 — implementation-ready; S178 operator-gated only for opening `PLAYOS_UNIVERSE_PUBLIC=1` | spec Sprint-178 … Sprint-181 |
| 182 | Account link eligibility gate + shell account state on local sign-in (Early Bird blocked at `/activate` and by the `playos-account` daemon; `shell_account_refresh()` loads the profile link state at sign-in/System enter — fixes "Not linked although linked") | done 2027-01-02 (`playos-cloud` `d62fb26`, `playos-platform-api` `e1dd504`, `playos-shell` `0f6188d`; BFF live, shell hot-swapped + daemon/libplayos bind-mounted on Ally; permanent dev image pending) | spec Sprint-182 |
| 183 | Account activation: Early Bird → active Player (admin Accounts tab at `auth.playos.dev/publisher`, accountd `/api/v1/admin/accounts` list/activate, publisher approval also clears `earlybird` → publisher + player, audit migration 0005, `activate-earlybird.sh` bulk script) | specified 2027-01-02 — implementation-ready; no operator gate | spec Sprint-183 |
| 184 | PlayOSUniverse public launch readiness, moderation & privacy ops (admin Profiles tab hide/unhide/delete + audit, `0006_profile_moderation.sql`, `PLAYOS_UNIVERSE_PUBLIC` launch/rollback runbook, `public-universe-smoke.sh`) | specified 2027-01-02 — implementation-ready; live launch operator-gated | spec Sprint-184 |
| 185 | Local profile ↔ PlayOSUniverse username match on device link (daemon reads the local name from `profiles.json` and rejects `name_mismatch`/`profile_name_unavailable` at link seal + refresh; shell pre-start validation, registration prefill, rename guard; libplayos `-EPERM` mapping; `login_hint`) | specified 2027-01-02 — implementation-ready; no operator gate | spec Sprint-185 |
| — | Emulation & simulation support (Lane Y) | **roadmap only** 2027-01-02 — no sprint; integration model (D1) and policy decision pending | [emulation-roadmap.md](emulation-roadmap.md), spec `emulation-roadmap.md` |
| — | **PlayOS Foundation consolidated roadmap** | all tracks/phases/gates 2027-01-02 | [foundation-roadmap.md](foundation-roadmap.md) — one view over spec lanes + device/glibc/emulation/ARM/OS-maturity roadmaps |
| 159–170 | Lane V OS maturity & polish (Phase 1–3 S159–S168; optional S169–S170) | specified 2027-01-02 — implementation-ready | `playos-memorymap/playos-maturity.md`, `playos-roadmap.md`, spec roadmap Lane V |
| 171 | Lane W memory-map housekeeping & docs health (S171) | done 2027-01-02 | spec roadmap Lane W, Sprint-171 Result |
| — | Maturity reviews (OS + shell + 10 module reviews 2027-01-02, with proposed polish sprint **placeholders** — no sprint docs written yet; module pages refreshed 2027-01-02) | reviewed 2027-01-02 | [MATURITY/README.md](MATURITY/README.md), [playos-maturity.md](playos-maturity.md), [playos-roadmap.md](playos-roadmap.md) |

Parallel track: **P1–P4 shell maturity** (parallel session) — see `MODULES/shell/maturity-phase*.md`; **Phase 4 complete** (`shell 64d7af4`, pin `97fcac5`, `playos-tools 912cbe2`, spec `a2a21a9`; P4-S5 localization + OSK keypad latch `refdistro 0182474` + Ally OSK/ARP verification).

## Next up

**Remaining implementation order (reorganized 2027-01-02; authoritative: `playos-spec/src/sprints/roadmap.md` §"Lane start order" + §"Unimplemented sprint review and reorganized order"):**
all **33** unimplemented sprints reviewed — implementation-ready at spec level; ordered by
value/dependencies with parallel groups (**G0–G7**):

- **START HERE — Lane AA (G3) + Lane S code co-start (G4):** **S178** → (parallel) **S176
  Part B code** + **S183** → **S185**, then **S179 ∥ S180** → **S181** → **S184**
  (launch/moderation/privacy ops). Start with **S178 now**; S176 Part B `/account` code, S183
  (Early Bird→Player activation) and S185 (username-match link rule) run alongside; Lane V/
  X/Z can start in parallel the same day. **First lane to start: Lane AA.**
- **G0 operator/legal background (start day one, parallel with all code):** S155 legal
  entity/IP/trademark/counsel (gates S156, S157 marks, S176 wording, S173 loan); operator
  steps of S151 (AWS SES), S152 (Meta), S153 (Cloudflare), S172 handles, S173 GitHub/Discord,
  S174-T1 (ADR-0028/signing/scope), S175-T8 (VPS), S178 flag, S184 launch flip.
- **G1 reliability & QA (parallel from the start):** S131 (optional→pulled forward;
  prerequisite of S162) ∥ S159 → S160; S161 alongside S159–S160; **S162** after S131+S161
  completes Phase 1.
- **G2 runtime + storefront (parallel):** S174 (T1 decision + T2–T6 code now; G0–G2 first)
  → S175 code after S174-T2/T6 (T8 live rollout operator-gated); taxonomy decision + backfill
  tooling.
- **G4 remaining — identity/social/legal live segments (background; shared site files
  serialize):** S151 → S153; S152 → S172; S176 legal/email T8 after S155 + S151→S153;
  S155 → S156; S172 after S152-T2..T5.
- **G5 device programme:** S157 (code early; marks after S155/S153) → S173 (after
  S157-T3/T4/T6 + S172 + S156 + S155).
- **G6 OS polish Phase 2–3:** S163 ∥ S164 (after S162/S161) → S165 ∥ S168 → S166 → S167
  (shell/i18n serialize; S166 after S160/S164/S165 strings) → optional S169 ∥ S170 last.
- **G7 optional diagnostics:** S65 (profiling image) and S66 (on-device HUD, after S161) —
  optional, non-blocking.

**Serialization rules:** `S131→S162` · `S159→S160` · `S161→S164–S168` · `S152→S172` ·
`S151→S153` · `S155→S156/S157-marks/S176-wording/S173` · `S153+S155→S156/S157` ·
`S157+S172+S156→S173` · `S174-T2/T6→S175` · `S175 portal pins→S180` (or coordinate) ·
`S176-PartB→S179` · `S178→S179/S180` · `S179→S181` · `S178–S181+S176-PartB→S184` ·
`S182→S183` · `S182/S183→S185` · `S165→S166/S169` ·
`S166→S167` · `S160/S164/S165→S166`. Shared files: foundation site/i18n (S152/S153/S155/S156/S157/S172/
S176/S181/S183/S184 coordinate), marketplace/portal (S174→S175→S180; S176 before S179), cloud
(S151/S153/S176/S178/S179/S183/S184; S185 daemon coordinate), shell/i18n (S166→S167; S165/S168 coordinate).

Parked/not scheduled: S20 (media/browser), Lane Y emulation roadmap (G-E0 gate), optional
S65/S66/S131/S169/S170; S177/S182 done 2027-01-02; S140 closed 2027-01-02; S154/S171 done.
S183 (account activation) is specified and code-ready now in G4 (after S182).
Parked checks tracked in §Parked checks; Lane V details in `playos-maturity.md`/`playos-roadmap.md`;
runtimes in `glibc-guest-runtime-roadmap.md`, `sdk-roadmap.md`, `foundation-roadmap.md`.

**S171 note:** memory-map housekeeping (Lane W) is implemented 2027-01-02 — STATUS split into this
dashboard + archive pages, gotchas split into index + `GOTCHAS/` pages, `MODULES/sdk.md` split,
`CONTRIBUTING.md` header added, MkDocs warnings fixed, `check-map.sh`/`token-audit.sh`/`serve-map.sh`
extended, docs-health CI `map-check.yml` added; `tools/check-map.sh` passes 0 failures/0 warnings.

## Pins vs HEAD (drift = image does not contain local work)

| Component | Pin | HEAD | Drift |
|---|---|---|---|
| spec | `a2a21a9` | `890a40c` | spec/doc-only: S184/S178–S181 realign, lane start order, S185 alignment (no image change) |
| init | `ecb1d4d` | `ecb1d4d` | — (ARP probe retry) |
| compositor | `5e78dd5` | `5e78dd5` | — |
| runtime | `9d596b2` | `9d596b2` | — |
| platform-api | `4eda928` | `e1dd504` | S182 earlybird link error mapping (local repo ahead of pin/image; no ABI change) |
| shell | `64d7af4` | `64d7af4` | — (P4-S5 localization + device OSK flow runner) |
| samples | `8085cb4` | `8085cb4` | — (audio reopen on resume) |
| reference-devices | `d810e84` | `d810e84` | — |
| cloud | `c18ed82` | `d62fb26` | web/BFF-only: S150/S158 + S177 media proxy/Caddy + S182 link-eligibility/BFF (VPS web, not OS image) |
| playos-tools | `912cbe2` | `912cbe2` | — (P4-S3 devd smoke suite min_fps) |
| marketplace | `72fb6d0` | `4b2f5fe` | web/portal-only: S150/S158 + S177 store-hosted screenshot media + icon/portal follow-ups (server; worker pin unchanged) |
| raylib / buildroot | `dbc56a8` (6.0) / `b13b064` (2027.02-git) | — | — |

Full per-sprint pin notes: [`STATUS-ARCHIVE-PINS.md`](STATUS-ARCHIVE-PINS.md). `versions.lock` is the
contract for fresh clones and CI; the workspace builds the working tree because `src/playos-*` are
symlinks to the sibling repos. Kernel `7.4` (S83; production readback and Ally live-USB boot remain
parked). The Ally was last observed online on `dev-v0.3.59` (2027-01-02, real s2idle resume
validated; ARP retry fix and dev-v0.3.60 OTA pending; ext4 microSD mounted at
`/run/media/sdcard`).

## Parked checks (code done, proof missing)

Full text of every parked check (evidence, blockers, operator steps) lives in
[`STATUS-ARCHIVE-PARKED.md`](STATUS-ARCHIVE-PARKED.md); this is the index.

| # | Parked check | Detail |
|---|---|---|
| 1 | S32 tone feel and motion | [full](STATUS-ARCHIVE-PARKED.md) |
| 2 | S28/S29 input matrix on the Ally | [full](STATUS-ARCHIVE-PARKED.md) |
| 3 | S22 partial-upload rendering | [full](STATUS-ARCHIVE-PARKED.md) |
| 4 | S15 desktop windowed run | [full](STATUS-ARCHIVE-PARKED.md) |
| 5 | S14.5 forced failure | [full](STATUS-ARCHIVE-PARKED.md) |
| 6 | S14.5 standalone installer rerun | [full](STATUS-ARCHIVE-PARKED.md) |
| 7 | Live-path boot 5.63 s | [full](STATUS-ARCHIVE-PARKED.md) |
| 8 | F3 no-DRM case | [full](STATUS-ARCHIVE-PARKED.md) |
| 9 | S39 controller/audio/suspend | [full](STATUS-ARCHIVE-PARKED.md) |
| 10 | S60 human/perf checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 11 | S53 METracker human checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 12 | S62/S63 production-image gating and QEMU FPS thresholds | [full](STATUS-ARCHIVE-PARKED.md) |
| 13 | S75 active-interaction frame timing | [full](STATUS-ARCHIVE-PARKED.md) |
| 14 | S76 on-device icon fallback exercise | [full](STATUS-ARCHIVE-PARKED.md) |
| 15 | S83 Ally live-USB boots and on-device 3-strike rollback | [full](STATUS-ARCHIVE-PARKED.md) |
| 16 | S64 benchmark follow-ups | [full](STATUS-ARCHIVE-PARKED.md) |
| 17 | S84 follow-ups | [full](STATUS-ARCHIVE-PARKED.md) |
| 18 | S25 residual device checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 19 | S87 image assertions and full builds | [full](STATUS-ARCHIVE-PARKED.md) |
| 20 | S96 human checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 21 | S88/S96 image/OTA closure | [full](STATUS-ARCHIVE-PARKED.md) |
| 22 | S89 hardware-feel checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22a | S98 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22b | Wi-Fi after warm reboot — resolved by Sprint 114 (2026-12-26) | [full](STATUS-ARCHIVE-PARKED.md) |
| 22c | S99 Bluetooth parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22d | S100 DRM panic parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22e | S115 Settings hub / Bluetooth tab parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22f | S116 Lucide icon-pack parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22g | S94 on-device deploy parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22h | S24 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 22i | S119 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 23 | S108 human/hardware checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 24 | S120 operator-gated checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 25 | S118 operator/retention checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 26 | S129 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 27 | S133 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 28 | S126 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 29 | S125 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 30 | S137 residual parked check | [full](STATUS-ARCHIVE-PARKED.md) |
| 31 | S138 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 32 | S139 parked checks | [full](STATUS-ARCHIVE-PARKED.md) |
| 33 | S140 parked checks — closed 2027-01-02 | [full](STATUS-ARCHIVE-PARKED.md) |
| 34 | S144 parked check | [full](STATUS-ARCHIVE-PARKED.md) |
| 35 | S101 residual device checks | [full](STATUS-ARCHIVE-PARKED.md) |

## Settled — do not re-investigate

- Shell's ~8 fps idle rate is the **idle policy**, not a defect; animated UI must mark itself busy.
- Samples do not ack `BACKGROUND`; init `SIGSTOP`s them. Known, cosmetic.
- The LVGL shell is retired (ADR-0014); `playos-lvgl` remains only for the overlay OSK.
- Image CI is manual-only (`qemu-build`, `intel-build`, `production-build`); releases are tag-driven (`v*`, `dev-v*`) — see `RECIPES/12`.
- `03-repositories.md`-era claims that Wi-Fi/installer/recovery are unbuilt are obsolete.
- 2026-09-12 / 09-13 fixes (RollbackSlot `boot.json`, 4 s recovery watch, hidden-overlay input,
  Ally d-pad, screencopy SIGABRT, overlay first-show dismiss, F3) are closed — details in `09-next-steps.md`.
- **T9 CI release run:** `release.yml` dry-run run `49654764851` completed green (2026-12-15; no GitHub release created).
- **ARM/ARM64 is not a 2027 target** — Android handheld volume is locked/embedded and ARM Linux console enablement is only emerging; re-open triggers, phases A0–A6 and effort are in [arm-roadmap.md](arm-roadmap.md).

## Open follow-ups (not sprint work)

- Installer `wipefs`-on-reinstall symptom never re-tested since the mount-release change.
- Internal install runs the **old** kernel: the A/B payload is rootfs only.
- QEMU guest `compositor-stderr.log` showed stale lines once; dev tooling only.
- Spec `testing.md` gaps: P5 hostname identity, P6 missing dev tools, P7 `playos-ctl` unimplemented.
- `PlayOS Device Test` workflow failures `49671648706` and `49819885235` were preflight `doctor` failures with the Ally offline; rerun when the device is online (no code fault found).

## Archive

- [STATUS-ARCHIVE-1.md](STATUS-ARCHIVE-1.md), [STATUS-ARCHIVE-2.md](STATUS-ARCHIVE-2.md), [STATUS-ARCHIVE-3.md](STATUS-ARCHIVE-3.md), [STATUS-ARCHIVE-4.md](STATUS-ARCHIVE-4.md), [STATUS-ARCHIVE-5.md](STATUS-ARCHIVE-5.md) — sprint evidence table parts
- [`STATUS-ARCHIVE-PARKED.md`](STATUS-ARCHIVE-PARKED.md) — full parked checks
- [`STATUS-ARCHIVE-PINS.md`](STATUS-ARCHIVE-PINS.md) — full pin/HEAD notes
- [`STATUS-ARCHIVE-NOTES.md`](STATUS-ARCHIVE-NOTES.md) — historical completed-track notes
- [`05-sprint-status.md`](05-sprint-status.md) — append-only chronological sprint log
