# STATUS

> **scope** the only current-state document in this map ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/roadmap.md`, `playos-refdistro/versions.lock`, repo HEADs ·
>
> States: `done` · `progress` · `spec` (specified, no code) · `parked` (code done, verification open).
> Evidence: `device` (ROG Ally) · `qemu` · `zenbook` · `host` (ctest) · `none`.
> **cost** ~3.4k tokens · archived detail: [STATUS-ARCHIVE-1.md](STATUS-ARCHIVE-1.md), [STATUS-ARCHIVE-2.md](STATUS-ARCHIVE-2.md), [STATUS-ARCHIVE-3.md](STATUS-ARCHIVE-3.md), [STATUS-ARCHIVE-4.md](STATUS-ARCHIVE-4.md), [STATUS-ARCHIVE-5.md](STATUS-ARCHIVE-5.md), [parked checks](STATUS-ARCHIVE-PARKED.md), [pins](STATUS-ARCHIVE-PINS.md), [notes](STATUS-ARCHIVE-NOTES.md)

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
| — | Emulation & simulation support (Lane Y) | **roadmap only** 2027-01-02 — no sprint; integration model (D1) and policy decision pending | [emulation-roadmap.md](emulation-roadmap.md), spec `emulation-roadmap.md` |
| — | **PlayOS Foundation consolidated roadmap** | all tracks/phases/gates 2027-01-02 | [foundation-roadmap.md](foundation-roadmap.md) — one view over spec lanes + device/glibc/emulation/ARM/OS-maturity roadmaps |
| 159–170 | Lane V OS maturity & polish (Phase 1–3 S159–S168; optional S169–S170) | specified 2027-01-02 — implementation-ready | `playos-memorymap/playos-maturity.md`, `playos-roadmap.md`, spec roadmap Lane V |
| 171 | Lane W memory-map housekeeping & docs health (S171) | done 2027-01-02 | spec roadmap Lane W, Sprint-171 Result |
| — | Maturity reviews (OS + shell + 10 module reviews 2027-01-02, with proposed polish sprint **placeholders** — no sprint docs written yet) | reviewed 2027-01-02 | [MATURITY/README.md](MATURITY/README.md), [playos-maturity.md](playos-maturity.md), [playos-roadmap.md](playos-roadmap.md) |

Parallel track: **P1–P4 shell maturity** (parallel session) — see `MODULES/shell/maturity-phase*.md`; Phase 1–3 complete, P4-S1–P4-S4 implemented (`shell 5e612e2`, pin `84b553b`, `playos-tools 912cbe2`), P4-S5 (localization follow-up) remaining.

## Next up

**Remaining implementation order (revised 2027-01-02; matches `playos-spec/src/sprints/roadmap.md`):**
Lane R is complete (S141–S150, S158 done 2027-01-02), S154 licensing is done 2027-01-02,
S140 microSD is implemented and verified host+QEMU+ROG Ally (2027-01-02; all filesystem variants incl. ext4 verified), and
S20 is parked. Only optional S131 remains in the SDK track plus optional S65→S66; what remains
in the product queue is the operator/legal-gated work:

1. **S131 — Crash diagnostics and support bundles (optional, implementation-ready, local-only)** — no gate; safe in parallel.
2. **S151 — Amazon SES email delivery/verification/password reset** (Lane S) — code tasks + Mailpit rehearsal can land now; live enablement waits on AWS SES/DNS/SMTP credentials; unblocks S153.
3. **S153 — Official playos.dev addresses, mail DNS and website contacts** (Lane S) — after S151; Cloudflare/SES credentials + DNS required for live; shared site files free after S150 (add en/de i18n keys).
4. **S152 — Facebook/Instagram presence and content pipeline** (Lane S) — code tasks can run in parallel; Meta assets/token + approval gated for live.
5. **S172 — Multi-platform social footprint, cross-posting pipeline and community channels** (Lane S, specified 2027-01-02) — extends S152: accounts registry + `channels.html`, News page + Atom feed, adapters (Bluesky/Mastodon/X/Threads/YouTube/TikTok/Discord), clip renderer, Discord/GitHub Discussions/Reddit runbook, pillars + launch calendar; after S152-T2..T5; operator-gated on handle claiming/`_atproto` DNS TXT/credentials/audits. Handle probes (2027-01-02): `@playos` taken on YouTube/TikTok, `playos.bsky.social` squatted → use `playos.dev` domain handle.
6. **S155 — Legal entity, IP/trademark ownership and monetization readiness** (Lane T) — incorporation/IP/trademark steps can start immediately (operator/legal-gated); gates S156/S157.
7. **S156 — Donations, sponsorships and community funding** (Lane T) — after S155 entity/legal register + S154 (done) + S153 contacts; funding route/KYC/accountant gated.
8. **S157 — Device compatibility registry, porting kit and certification** (Lane U) — after S155 trademark/legal policy + S153 contacts; registry/porting kit/`playos device check` code may start early with honest Community-supported entries; Verified/Certified marks await S155/T1 agreements. **Device targets/order:** `playos-spec/src/device-roadmap.md` (2027-01-02 market research + value-based prioritisation; value-ordered waves W0 ASUS ROG/Xbox Ally → W1 Lenovo Legion → W2 mainstream AMD + Intel PC/AMD desktop → W3 Steam Deck → W4 Intel handhelds → W5 NVIDIA decision/desktop console; W-P boutique AMD community track; device-lab list + OEM targets).
9. **S173 — Community device porting programme and contributor pipeline** (Lane U, specified 2027-01-02) — `device-requests.json` wishlist + `/porting` page + adopt-a-device issues + live-boot quickstart + recognition + device-loan/micro-grants; after S157-T3/T4/T6, S172 (Discord/Discussions), S156 (fund); operator-gated on fund/loan wording + GitHub/Discord settings.
10. **S174 — Sandboxed glibc guest runtime** (Lane X, specified 2027-01-02) — system stays musl-only (ADR-0028); signed `gpk` type `runtime` package under `/data/runtimes/`, per-app compat root in a mount namespace (init), SDK `device-glibc` + `PT_INTERP` validation, Store runtime provisioning + shell badge; PlayOS compositor/overlay/OSK/reserved-buttons/lifecycle/sandbox preserved; ~12–18 sprints; operator-gated on ADR/signing/scope (S174-T1). See [glibc-guest-runtime-roadmap.md](glibc-guest-runtime-roadmap.md).
11. **S175 — Marketplace storefront maturity** (Lane Z, specified 2027-01-02) — live S149/S150/S158/S175 VPS deploy + reproducible 24-app publisher/category backfill (dry-run script + mapping + runbook), app-kind taxonomy decision (kinds stay categories; v1 `type` `game` + S174 distribution-only `runtime`; `theme` reserved/rejected; no `catalog-v1` change; catalog-v2 deferred), bounded display-only `tags`/`age_rating`/`requirements` on `app_metadata` (migration `0008`) + portal/publisher-console updates; starts after S174-T2/T6; live rollout S175-T8 operator-gated.
12. **S176 — Account gating, terms consent and email preferences** (Lane S, Part A done 2027-01-02 / Part B specified 2027-01-02) — Part A shipped: `earlybird` default group + `/welcome` + pre-launch Store gate (`playos-cloud` `ab36560`/`dfb8766`/`c18ed82`, `playos-marketplace` `b136ab7`/`72fb6d0`, `playos-foundation` `8b55552`). Part B: Terms/Privacy clickwrap at `terms_version`, append-only `playos_account.consents` ledger + accountd API + Keycloak attrs, BFF `/consent` gate + `/account` preferences + `/unsubscribe`/`/confirm` signed tokens, optional marketing consent (default off, double opt-in, RFC 8058 one-click), terms/privacy pages, SES templates (T8 parked until S151/S153). Operator/legal-gated on S155 wording/counsel; spec Sprint-176.
13. **S177 — Store-hosted screenshot media** (Lane Z, done 2027-01-02) — publisher screenshot uploads to the PlayOS Store: `PUT/DELETE /api/v1/marketplace/apps/{app_id}/media/{name}` + `GET .../media` + public `GET /media/{app_id}/{name}` (ETag/304), PNG/JPEG 16–4096 px, 5 MiB cap, 16 files/app, `media_upload`/`media_delete` audit kinds + migration `0008_marketplace_media.sql` (S175 migration renumbered `0009`), Caddy `/media/*`, BFF proxy + publisher console upload control; live 2027-01-02 with the 8 Creepers Crawl screenshots in `screenshots[]` (`playos-marketplace` `5097796`, `playos-cloud` `2e1c90c`, `playos-foundation` `aa526b7`); **app id renamed 2027-01-02** `com.playos.sample-jungle-cave` → `com.playos.creepers-crawl` (1.0.1 + 1.0.2 re-published under the new id with a delta, 8 screenshots re-uploaded, metadata re-applied, old app entry removed; game repo `32f5cef`/`e6d8cd1`, Ally refreshed + installed copy moved to the new id).
14. **Lane V — OS maturity & polish (S159–S170, specified 2027-01-02, implementation-ready):** recommended next implementation wave — Phase 1 S159 Boot/Update/Rollback → S160 Installer/Recovery UX → S161 Device QA/CI automation → S162 Diagnostics (requires S131) → Phase 2 S163 Security/Release ops → S164 Storage/Data lifecycle → Phase 3 S165 Power/Thermal/Display/Audio → S166 Localization/Accessibility → S167 Store/Library UX → S168 Networking/Bluetooth → optional Phase 4 S169 Audio Service / S170 Input Service. Details: `playos-memorymap/playos-maturity.md`, `playos-roadmap.md`, `playos-spec/src/sprints/roadmap.md` Lane V.
15. **S171 — Memory-Map Housekeeping and Documentation Health (Lane W; done 2027-01-02, docs-only):** `STATUS.md` dashboard + 5 archive parts, `08-gotchas.md` index + 6 `GOTCHAS/` pages, `MODULES/sdk/` 3 pages, `CONTRIBUTING.md` header, MkDocs warning-free, docs-health CI `map-check.yml`; `tools/check-map.sh` passes 0 failures/0 warnings.

16. **S178–S181 — PlayOSUniverse public web front and playos.dev information architecture** (Lane AA, specified 2027-01-02, implementation-ready): **S178** public read-only `/api/v1/public/*` on `auth.playos.dev` (public leaderboards top-N, achievement definitions, opt-in public profiles), private-by-default `profiles` model (handle/display name/visibility) + accountd profile endpoints, HMAC `Player <short>` labels, CORS/rate-limit/ETag, `PLAYOS_UNIVERSE_PUBLIC=1` flag → **S179** BFF `/account` profile section + SSR `/u/<handle>` + account-menu links → **S180** Store app-page Leaderboards/Trophies sections (S178 APIs) → **S181** playos.dev grouped nav + PlayOSUniverse page (static). Details: spec Sprint-178…Sprint-181, roadmap Lane AA.

**Strict single-owner order (recommended):** Lane V: S131 → S159 → S160 → S161 → S162 → S163 → S164 → S165 → S166 → S167 → S168 → *(optional S169 → S170)*; Lane Z storefront: S175 after S174-T2/T6 (code parallel-safe, T8 live rollout operator-gated); Lane AA universe web: S178 → S179 → S180 → S181 (S180 parallel to S179 after S178); operator/legal-gated Lane S/T/U: S151 → S153 → S152 → S172 → S155 → S156 → S157 (in parallel as credentials/legal steps allow).
**Parallel waves:** (A) identity/site code: S151 → S153 code, S152 code → S172 code, optional S131 (coordinated with S150 i18n checkers); (B) legal/entity: S155 steps start immediately; (C) S156 after S155; (D) S157 after S155 policy (code earlier, marks later). All six S sprints are implementation-ready; live enablement waits on operator credentials/approvals. Parked checks are tracked in §Parked checks.

**S171 note:** memory-map housekeeping (Lane W) is implemented 2027-01-02 — STATUS split into this
dashboard + archive pages, gotchas split into index + `GOTCHAS/` pages, `MODULES/sdk.md` split,
`CONTRIBUTING.md` header added, MkDocs warnings fixed, `check-map.sh`/`token-audit.sh`/`serve-map.sh`
extended, docs-health CI `map-check.yml` added; `tools/check-map.sh` passes 0 failures/0 warnings.

## Pins vs HEAD (drift = image does not contain local work)

| Component | Pin | HEAD | Drift |
|---|---|---|---|
| spec | `c4dd7a2` | `c4dd7a2` | — (S97 dev-v0.3.59 resume validation) |
| init | `ecb1d4d` | `ecb1d4d` | — (ARP probe retry) |
| compositor | `5e78dd5` | `5e78dd5` | — |
| runtime | `9d596b2` | `9d596b2` | — |
| platform-api | `4eda928` | `4eda928` | — |
| shell | `5e612e2` | `5e612e2` | — (P4-S4 scripted input smoke) |
| samples | `8085cb4` | `8085cb4` | — (audio reopen on resume) |
| reference-devices | `d810e84` | `d810e84` | — |
| cloud | `c18ed82` | `2e1c90c` | web/BFF-only: S150/S158 + S177 publisher media proxy/Caddy (VPS web, not OS image) |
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
