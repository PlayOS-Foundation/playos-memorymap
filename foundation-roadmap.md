# PlayOS Foundation — consolidated roadmap

> **scope** one planning view for the PlayOS Foundation: every track, its state, the value-ordered execution strategy (what first, what last, what we refuse), owner gates, effort and open decisions — consolidating the spec roadmap plus the device, glibc-runtime, emulation, ARM and OS-maturity roadmaps ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/roadmap.md` (lanes/sprints) + the individual roadmaps linked in §9; this page is a map, not a new contract ·
> **cost** ~6.8k tokens

## 1. How to use this page

The PlayOS Foundation now has several roadmaps born in different discussions. This page
puts them on **one timeline with one dependency and gate list** so the owner can decide
“what next” without reading five documents. Detail always lives in the sources:

- **Sprint lanes/order** → `playos-spec/src/sprints/roadmap.md` (§“Implementation order”).
- **OS maturity** → [`playos-roadmap.md`](playos-roadmap.md) + [`playos-maturity.md`](playos-maturity.md) (Lane V, S159–S170).
- **Device support** → `playos-spec/src/device-roadmap.md` (value model §5, waves W0–W5 + W-P).
- **Guest glibc runtime** → `playos-spec/src/sprints/Sprint-174.md` (Lane X) + [`glibc-guest-runtime-roadmap.md`](glibc-guest-runtime-roadmap.md).
- **Emulation/simulation** → `playos-spec/src/emulation-roadmap.md` (Lane Y) + [`emulation-roadmap.md`](emulation-roadmap.md) — roadmap only, decision **D1** open.
- **ARM** → [`arm-roadmap.md`](arm-roadmap.md) — watchlist, not a 2027 target.
- **Current state** → [`STATUS.md`](STATUS.md).

## 2. State at a glance (2027-01-02)

| State | What is in it |
|---|---|
| **Done / shipped** | Platform MVP through S140 (S140 microSD closed 2027-01-02 incl. ext4/Ally evidence; boot, init, compositor, shell, Store client/worker, profiles, sandbox, A/B/rollback, installer/recovery, cloud saves, SDK, agent-native surface), Lane R public web S141–S150 + S158, licensing S154, memory-map health S171, S176 Part A (Early Bird `/welcome` + pre-launch Store gate), S177 store-hosted publisher media, S182 account link eligibility gate + shell account state; live web `playos.dev` / `store.playos.dev` / `auth.playos.dev` |
| **Specified & implementation-ready (sprints exist)** | **Lane V** OS maturity S159–S168 (+ optional S169–S170; S162 needs S131); **Lane S** S151 (SES), S153 (addresses/contacts), S152 (FB/IG), S172 (multi-platform social + community channels); **Lane T** S155 (legal entity/IP/trademark), S156 (donations); **Lane U** S157 (device registry/porting/certification), S173 (community porting programme); **Lane X** S174 (sandboxed glibc guest runtime); **Lane Z** S175 (marketplace storefront maturity — live metadata rollout, app-kind taxonomy, extended metadata; specified 2027-01-02, live rollout operator-gated); **Lane S** S176 (account gating/terms consent/email preferences — Part A Early Bird + pre-launch gate shipped; Part B consent ledger/preferences specified 2027-01-02, operator/legal-gated on S155 wording + S151→S153 email); optional **S131** crash diagnostics (pulled forward as S162 prerequisite in the reorganized order); **Lane AA** S178–S181 + **S184** (PlayOSUniverse public read API + privacy model, `/account` + `/u/<handle>` profiles, Store app-page Leaderboards/Trophies, playos.dev IA + Universe page, public launch readiness/moderation/privacy ops — specified 2027-01-02, implementation-ready); **Lane S** S183 account activation (Early Bird → Player admin Accounts tab + bulk script, publisher approval clears `earlybird` — specified 2027-01-02, no operator gate, after S182 done) and **S185** local profile ↔ PlayOSUniverse username match on device link (specified 2027-01-02, no operator gate, after S182/S183) |
| **Roadmap only — no sprint yet** | **Lane Y** emulation/simulation (E0–E3, decisions D1–D9); **device waves** W0–W5/W-P in `device-roadmap.md` (need per-wave sprints); **ARM64** (`arm-roadmap.md`, A0–A6, triggered) |
| **Parked / watchlist** | S20 native media/browser (parked); S65→S66 profiling/HUD (optional); NVIDIA dGPU decision (W5); Steam/Proton (separate ADR); Switch/current-gen emulation (do-not-ship); Steam Deck 2, Legion Go Beam, 2027 refreshes (watchlist); ARM triggers |
| **Operator / legal gates open** | S155 entity/IP/trademark + counsel; S151 AWS SES; S152 Meta; S153 Cloudflare; S172 handles/DNS/Discord/GitHub; S156 funding route; S157 tier/mark + agreement; S173 GitHub/Discord/budget; S174 ADR-0028/signing/scope; emulation E0 policy/counsel; device-lab budget |

## 3. Tracks (consolidated)

| # | Track | Source | State | Next concrete action |
|---:|---|---|---|---|
| A | **Legal & foundation** (entity, IP, trademarks, counsel, terms) | S155 (S154 done, S153 contacts) | specified, operator/legal-gated | Owner starts incorporation/IP/trademark steps; gates S156, S157 marks, S154 review, emulation counsel, S174 ADR sign-off |
| B | **Identity, mail, website** (SES, official addresses, contacts, security.txt) | S151 → S153 (Lane R done) | specified, operator-gated | S151 code + Mailpit rehearsal now; live after AWS SES/DNS; S153 after S151 |
| C | **Social & community presence** (FB/IG pipeline, multi-platform, Discord/Discussions) | S152 → S172 | specified, operator-gated | S152 code → S172 code; owner claims handles + `_atproto` TXT + Discord/GitHub settings (S172-T1) |
| D | **OS maturity & polish** (boot/update, installer/recovery, QA/CI, diagnostics, security/release ops, storage, power/thermal/display/audio, i18n/a11y, store/library, networking/BT) | Lane V S131/S159–S168 → optional S169–S170; [`playos-roadmap.md`](playos-roadmap.md) | specified, implementation-ready | Start **Phase 1: S131 ∥ S159 → S160; S161 alongside → S162** |
| E | **Device support waves** | `device-roadmap.md` (value model; W0–W5, W-P) | roadmap (per-wave sprints to write) | **W0 ASUS ROG/Xbox Ally family** (Ally X → Xbox Ally/X → X20), then W1 Lenovo Legion; approve device-lab budget |
| F | **Device programme** (registry/tiers/conformance, community porters) | S157 + S173 | specified, operator/legal-gated (S157-T1, S173-T1) | S157 code (registry/porting kit/`playos device check`) now; S173 after S157-T3/T4/T6 + S172 + S156 |
| G | **Guest glibc runtime** (system stays musl; runtime package + compat root + SDK profile) | S174 (Lane X) G0–G6 + [`glibc-guest-runtime-roadmap.md`](glibc-guest-runtime-roadmap.md) | specified, implementation-ready; T1 gates | Owner approves ADR-0028/signing/Wayland-only scope; code G0–G2 now (contract, runtime build, init compat root) |
| H | **Emulation & simulation** (retro/PS1/PSP → PS2/GC/Wii/NDS/computers → PS3/Vita) | Lane Y + [`emulation-roadmap.md`](emulation-roadmap.md) | roadmap only; D1 (dedicated UI vs Shell-launched) open | Close **G-E0** (policy + counsel + spike + D1/D2); needs S174 (+ G6 Qt/GTK) for E2/E3 |
| I | **ARM64 support** | [`arm-roadmap.md`](arm-roadmap.md) A0–A6 | watchlist — not 2027 | Re-open only on a trigger (open-boot ARM handheld / SteamOS-on-Arm maturity / OEM case) + A0 budget |
| J | **Parked / optional** | S20, S65→S66, Steam/Proton, NVIDIA (S131 optional in title but pulled forward as S162 prerequisite) | parked/optional | Re-evaluate with Lane V/S174 context; no action by default (S140 closed 2027-01-02) |
| K | **Marketplace storefront maturity** (live S149/S150/S158/S175 deploy + 24-app metadata backfill, app-kind taxonomy, `tags`/`age_rating`/`requirements`) | S175 (Lane Z) — spec working tree 2027-01-02 | specified, implementation-ready; live rollout S175-T8 operator-gated | S175 code after S174-T2/T6 (coordinate gpk/meta edits); operator authorises VPS deploy + backfill |
| L | **Account consent, terms & email preferences** (versioned Terms/Privacy clickwrap, append-only consent ledger, `/account` preferences, double opt-in + one-click unsubscribe, terms/privacy pages) | S176 (Lane S) — Part A shipped (Early Bird/default group + `/welcome` + pre-launch Store gate); Part B specified 2027-01-02 | Part A done; Part B implementation-ready; operator/legal-gated (S155 wording/counsel, S151→S153 email for sending) | T2–T7 code now; T1 legal wording is the gate; T8 email flow after S151/S153 live |
| M | **PlayOSUniverse public web front + launch ops — START FIRST** (public read APIs + privacy model, account hub + public profile, Store app-page Leaderboards/Trophies, playos.dev IA + PlayOSUniverse page, moderation/privacy ops/launch runbook) | S178 → S179 ∥ S180 → S181 → S184 (Lane AA) — specified 2027-01-02 | specified, implementation-ready | S178 first (public read API + `PLAYOS_UNIVERSE_PUBLIC` flag); S179 + S180 after S178; S181 after S179 (static site-only); S184 admin moderation/launch runbook/smoke after S178–S181/S176 Part B (live flip operator-gated) |
| N | **Account link eligibility, activation & username-match rule — CO-START with Lane AA** | S182 (done 2027-01-02) → S183 ∥ S185 (specified 2027-01-02) | S182 done; S183/S185 implementation-ready, no operator gate | S183 admin Accounts tab (`auth.playos.dev/publisher`) + accountd `/api/v1/admin/accounts` + publisher approval clears `earlybird` + bulk `activate-earlybird.sh`; S185 daemon enforces username == local profile name at link seal/refresh, shell pre-check/registration prefill/rename guard; coordinate publisher console/i18n with S175/S176/S177/S181 and shell files with S166/S167 |

## 4. Execution strategy — revised value order (surprise-the-world plan)

The earlier phases were dependency-ordered. This revision is **value-ordered and
ruthless**: every move must grow at least one of four flywheels, and nothing starts before
the floor it stands on is trustworthy.

1. **Player love** — reliability + console feel on the devices people already own.
2. **Library size** — the games/apps that actually run: existing Linux/glibc games +
   emulation (no Steam dependency) + SDK games.
3. **Community leverage** — porters, contributors, social proof: device coverage without
   buying every device.
4. **Trust & partnerships** — legal entity, licensing, certification, OEM conversations.

**Ordering rules:** (a) fix the reliability floor before any “wow”; (b) never schedule a
feature ahead of its real dependency (runtime / toolkit / legal gate); (c) run the *operator
stream* in the background from day one — it is cheap for you and blocks the loudest items;
(d) one flagship demo per phase, not five at once. The canonical review and per-sprint order
with parallel groups **G0–G7** is `playos-spec/src/sprints/roadmap.md` §"Unimplemented sprint
review and reorganized order (2027-01-02)"; this section mirrors its value order.

### 4.1 P0 — what to do FIRST: the floor + the first wow (2027 Q1)

**Owner stream (start today, run in background):** S155 legal entity/IP/trademarks/counsel;
S151 SES → S153 Cloudflare/contacts; S152 Meta; S172-T1 handles/`_atproto` TXT/Discord/
GitHub; S157-T1 tier/marks; S174-T1 ADR-0028/signing/scope; S173-T1 GitHub/Discord/budget;
S175-T8 live store deploy + 24-app metadata backfill; approve the W0/W1 device-lab budget.

**Code critical path, in this order (parallel streams marked ∥; G0 operator stream runs
throughout):**

1. **START FIRST — G3 Lane AA + G4 Lane S code co-start:** **S178** → **S176 Part B
   `/account` code** ∥ **S183** → **S185** → **S179 ∥ S180** → **S181** → **S184** (launch/
   moderation/privacy ops). *Why first:* code-only, no operator gate, cheap visible public web
   front; S176 Part B/S183/S185 are small code slices that unlock `/account`, account
   activation and correct device linking. **First lane to start: Lane AA.**
2. **G1 — reliability floor (parallel from day one):** **S131** (optional in name,
   prerequisite of S162) ∥ **S159** → **S160**; **S161** runs alongside S159–S160; **S162**
   after S131+S161. *Why:* the first thing a reviewer or a player judges is whether the OS is
   trustworthy; S161’s automation makes every later device and runtime wave cheaper.
3. **G2 — runtime + storefront (parallel):** **S174** (T1 ADR-0028/signing/scope decision +
   T2–T6 code now with dev keys; G0–G2 then G3–G5) → **S175** code after S174-T2/T6 (T8 live
   rollout operator-gated; includes S149/S150/S158 deploy + 24-app backfill). *Why now:* the
   single biggest library unlock and cheap visible storefront quality; S174-T2/T6 gate S175.
4. **G4 remaining — identity/social/legal live segments (background, parallel):** S151 → S153
   code/live, S152 → S172 code/live, S176 legal wording/email T8 after S155 and S151→S153,
   S156 after S155+S153; shared site files serialize; live enablement waits credentials/legal.
5. **G5 — device programme (parallel):** S157 code → `PORTING.md`/`playos device check`/
   devices page; S173 after S157-T3/T4/T6 + S172 + S156. **Device W0 — ASUS family:**
   ROG Ally X → ROG Xbox Ally / Ally X → Xbox Ally X20. *Why now:* community + social proof
   must be in place before the M1 launch.

**Milestone M1 — “It just works on the ROG/Xbox Ally”** (end of P0): Lane V Phase 1
green; W0 devices Verified; S157 registry + devices page live; S175 storefront live;
Lane AA public web front + S184 launch ops live (or flagged-ready);
S152/S172 live where credentials exist; S174 compat root boots a glibc guest; S173
programme open; S178–S181 public web front live where the public flag is enabled.

### 4.2 P1 — NEXT: the library explosion (2027 Q2)

6. **S174 G3–G5** — SDK `device-glibc` profile, Store runtime provisioning + shell badge,
   evidence. *Why:* turns PlayOS from “runs our SDK games” into “runs existing Linux games”.
7. **Emulation E0 policy chain → E1** — policy/allowlist/legal test pack + counsel (with
   S155) + spike + **D1/D2 decisions** → E1 (retro/PS1/PSP via opt-in Store “Emulation”
   packages). *Why:* the viral handheld demo, and E0 can run while S174 finishes; E1 uses
   S174’s runtime (or musl-native RetroArch/PPSSPP).
8. **Device W1 — Lenovo Legion family** (Go S → Go 2 → Go): SteamOS-proven hardware and
   the #1 PC-vendor relationship path.
9. **W2 start + the desktop promise** — MSI Claw A8, Acer Nitro Blaze 8; finish Intel PC
   (S13) validation + generic AMD desktop image. *Why:* pays the public “Intel PCs with AMD
   GPUs” claim before the NVIDIA decision.
10. **S156 donations** (after S155) to fund the device lab/community loans; **S157
    Certified/OEM** groundwork (agreement terms); **Lane V Phase 2–3 (parallel where marked):**
    **S164** storage/data ∥ **S163** security/release ops (S163 can trail — code starts earlier);
    then **S165** power/thermal/display/audio ∥ **S168** networking/Bluetooth; **S166**
    localization/accessibility → **S167** Store/Library UX (S166 after S160/S164/S165 strings;
    serialize shell/i18n edits); optional **S169** ∥ **S170** only if funded.

**Milestone M2 — “Your library runs on PlayOS”** (end of P1): S174 G0–G5 closed; Emulation
E1 live in Store with policy approved; W1 Verified; W2 started; S167/S165/S168 shipped;
M1 still true.

### 4.3 P2 — THEN: a real platform (2027 Q3–Q4)

11. **S174 G6** — Qt/GTK runtime + **Xwayland decision** (Wayland-first; Xwayland only if
    E2 emulators/desktop apps justify it).
12. **Emulation E2** — PS2 (OpenPS2BIOS), GameCube/Wii, NDS (D4 dual-screen), Dreamcast/
    Saturn, retro computers (DOSBox, ScummVM, C64/Amiga/ZX/MSX/Atari) — on S174 + Qt.
13. **Device W3 Steam Deck** (community-first, biggest handheld community for visibility)
    and **W2 finish** (Nitro Blaze 11/7 profiles, desktop/mini-PC).
14. **Lane V remainder** — any Lane V items that slip from P1 (**S163** security/release ops,
    **S164** storage/data lifecycle, **S166** localization/accessibility, **S167** Store/Library
    UX), plus optional **S169/S170** only if funded.
15. **S155 follow-through** — OEM Certified conversations with W0/W1 evidence; **S156 live**
    (donations/ledger); re-evaluate **S20** (media/browser), optional S65→S66.
16. **Community & launch cadence** — S173 contributors/adopt issues; S157 Verified tiers;
    S172 milestone campaigns (human-approved) for M2/M3.

**Milestone M3 — “A real platform”** (end of P2): Qt runtime + Emulation E2 live; Steam
Deck community tier; desktop promise true on `playos.dev`; S163/S164/S166 done; OEM
Certified talks (if S155/S157 gates clear); optional S169/S170 only if funded.

### 4.4 P3 — LAST: scale or skip (2028)

17. **Device W4 Intel handhelds** (MSI Claw 8 AI+/7 AI+/8 EX AI+, Acer Predator Atlas 8,
    OneXPlayer 3) — only when kernel/Mesa Arc G3 readiness is real; **W5** NVIDIA dGPU
    ADR decision + Steam Machine/desktop console.
18. **Emulation E3** — PS3 (RPCS3) / PS Vita (Vita3K): bring-your-own firmware, Qt runtime,
    advanced/community tier — only after E2 proves demand.
19. **ARM A0 spike** only if a trigger fires (open-boot ARM handheld, mature
    SteamOS-on-Arm, OEM case), then A1–A6 only on a funding/OEM case.
20. **Never / separate ADR:** Steam/Proton, 32-bit multilib, Switch/current-gen emulation,
    PC emulators (86Box), VR; watchlist devices (Steam Deck 2, Legion Go Beam, 2027
    refreshes) as they ship.

**Milestone M4 — “Scale”** (2028): Intel handhelds Verified; NVIDIA decision recorded;
E2 matured; OEM Certified program (if any); ARM only if triggered.

### 4.5 What we refuse to do (to keep the dream achievable)

- **No ARM in 2027** — 15–25 sprints would eat the whole year; watchlist only.
- **No Steam/Proton/32-bit/current-gen emulation** — legal and platform weight; separate ADRs.
- **No NVIDIA work before AMD desktop/Intel PC promise + W0–W2** — ADR first.
- **No Qt/GTK runtime or Xwayland before S174 G0–G5**; no E2/E3 emulation before E1 is live.
- **No new hardware beyond the W0/W1 device lab** until S173 community porting proves
  coverage without buying devices.
- **No big public launch before M1** — reliability + Verified devices + live storefront +
  social channels must exist first.
- **No coding blocked on legal**: code tasks proceed; only marks/Certified/donations/
  emulation-counsel wait for S155.

### 4.6 “Are we surprising yet?” — flywheel signals

| Signal | Gate |
|---|---|
| Boot to shell <5 s live / <3.5 s installed; 3-strike rollback + kernel-in-A/B proven | M1 |
| ≥3 Verified devices (Ally, Ally X, Xbox Ally/X) + registry/devices page live | M1 |
| Storefront live metadata (publisher/categories/kinds/tags) + clean store UX | M1 |
| glibc runtime package + SDK `device-glibc`; glibc guest plays 60 fps on Ally | M2 |
| ≥1 emulation wave live (E1) with approved policy and Store “Emulation” category | M2 |
| ≥10 community volunteers / ≥3 community profiles merged (S173 targets) | M2 |
| Steam Deck community port visible; desktop promise true on playos.dev | M3 |
| Qt runtime + E2 emulators (PS2/GC/Wii/NDS/computers) live | M3 |
| Legal entity + trademarks + donations live; ≥1 OEM conversation opened | M3 |
| Intel handhelds Verified; NVIDIA decision recorded; E3 optional | M4 |

## 5. Dependency and gate graph

```mermaid
flowchart LR
  S155["S155 legal entity / IP / trademark + counsel"]
  S151["S151 SES email"] --> S153["S153 addresses / DNS / contacts"]
  S152["S152 FB/IG"] --> S172["S172 social + community channels"]
  S155 --> S156["S156 donations"]
  S155 --> S157["S157 device registry / certification"]
  S155 --> E0["Emulation E0 policy + counsel"]
  S157 --> S173["S173 community porting programme"]
  S172 --> S173
  S156 --> S173
  S153 --> S155
  S153 --> S172
  S174["S174 glibc guest runtime"] --> G6["S174 G6 Qt/GTK + Xwayland"]
  G6 --> E2["Emulation E2 Qt emulators"]
  S174 --> E1["Emulation E1 (musl-native or runtime)"]
  S174 --> S175["S175 storefront maturity (live deploy + backfill, Lane Z)"]
  S155 --> S176["S176 account consent (terms/privacy clickwrap, ledger, preferences, email opt-in)"]
  S151 --> S176
  S153 --> S176
  S176 --> S176E["S176-T8 double opt-in + unsubscribe email (after SES live)"]
  S178["S178 public read APIs"] --> S179["S179 account hub + /u/<handle>"]
  S178 --> S180["S180 Store leaderboards/trophies"]
  S176 --> S179
  S179 --> S181["S181 playos.dev IA + universe page"]
  S175 --> S180
  S182["S182 link eligibility gate (done)"] --> S183["S183 Early Bird activation"]
  S182 --> S185["S185 username-match link rule"]
  S183 --> S185
  S178 --> S184["S184 launch readiness, moderation, privacy ops"]
  S179 --> S184
  S180 --> S184
  S181 --> S184
  S176 --> S184
  S183 --> S184
  E0 --> E1 --> E2 --> E3["Emulation E3 PS3/Vita"]
  V1["Lane V Phase 1: S131/S159–S162"] --> V2["Lane V Phase 2–3: S163 ∥ S164 → S165 ∥ S168 → S166 → S167"]
  W0["Device W0 ASUS"] --> W1["W1 Lenovo"] --> W2["W2 AMD + desktop"] --> W3["W3 Steam Deck"] --> W4["W4 Intel"] --> W5["W5 NVIDIA decision"]
  TRG["ARM trigger"] --> A0["ARM A0 spike"] --> A1["ARM A1–A6"]
```

## 6. Owner gates and open decisions (one list)

| Gate / decision | What the owner does | Unblocks |
|---|---|---|
| **G-Legal (S155)** | Incorporate (Cyprus Ltd), IP assignment, trademark filings (word/logo + Verified/Certified), counsel review (terms/privacy/CLA/commercial licence/emulation policy/loan agreement) | S156, S157 marks, S154 legal review, S174 ADR sign-off, emulation G-E0, S173 loans |
| **G-Consent (S176)** | Approve Terms/Privacy + marketing-consent wording, age/eligibility and `terms_version` (counsel via S155); pick marketing sender (`news@`/`updates@`) | S176 Part B live consent gate/preferences; marketing double-opt-in emails (also needs S151→S153) |
| **G-Identity (S151)** | AWS SES account/`eu-central-1`, verify `playos.dev` (DKIM, MAIL FROM, DMARC), SMTP creds | S153 live, email verification/reset |
| **G-Contacts (S153)** | Cloudflare DNS move, Email Routing aliases, SES Send-as | official addresses, `security.txt`, website contacts (S155/S156/S157/S172/S173) |
| **G-Meta (S152)** | Meta Business portfolio, FB Page, IG Professional, app/App Review, token | S152 live posts |
| **G-Handles (S172-T1 / S173-T1)** | Claim handles (`@playosdev` YT/TikTok, X/IG/Mastodon, Bluesky `playos.dev` via `_atproto` TXT), Discord server + webhook + roles, GitHub labels/Discussions, launch approval | S172 live, S173 programme |
| **G-StoreDeploy (S175-T8)** | Authorise live VPS deploy + backup, run the reproducible 24-app publisher/category backfill (dry-run → apply), extended smoke/rehearsal | live `store.playos.dev` metadata/storefront (S149/S150/S158/S175) |
| **G-Funds (S156)** | Funding route (GitHub Sponsors/company/fiscal host), KYC, accountant wording, device-fund caps | S156 live, S173 loans/micro-grants |
| **G-Device (S157-T1)** | Approve tier names/marks, agreement/fees/SLA, trademark filing | Verified/Certified marks, OEM conversations |
| **G-Runtime (S174-T1)** | Approve ADR-0028, runtime signing-key policy, Wayland-only V1 scope (no Xwayland/Qt/GTK/Steam/32-bit), Store-package delivery | S174 implementation + G6 later |
| **G-Emulation-E0** | Approve emulation policy (counsel), review E0 spike, decide **D1** (dedicated UI / Shell-launched / hybrid), **D2** distribution, D3–D9 | Lane Y sprints |
| **G-DeviceLab** | Approve device-lab budget (~5–7 units; W0/W1 priority) | W0/W1/W2 device work |
| **G-NVIDIA (W5)** | Decide NVIDIA desktop path (ADR) | W5 implementation |
| **G-ARM** | Trigger fires (open-boot ARM handheld / SteamOS-on-Arm maturity / OEM case) + A0 board budget | ARM A0 |

## 7. Effort roll-up (order of magnitude, not a commitment)

| Track | Sprints / effort |
|---|---:|
| Lane V OS maturity (S131 + S159–S168; + optional S169–S170) | 11 (+2 optional) |
| S174 guest glibc runtime G0–G5 (+ G6 follow-ups) | 12–18 (+9–16 for Qt/GTK + Xwayland) |
| Device waves W0–W5 (+ W-P continuous) | W0 4–5 · W1 5–6 · W2 5–6 · W3 2–3 · W4 6–9 · W5 3–5+ · W-P 0.5–1/profile |
| Emulation Lane Y (E0+E1 · E2 · E3) | 8–12 · +8–12 · +4–8 (after S174/G6) |
| Lane S/T/U sprints (S151–S153, S152, S155–S157, S172–S173) | code days–1–2 weeks each; heavily operator/legal-gated |
| Lane Z S175 marketplace storefront (code T1–T7, live rollout T8, close-out T9) | ≈ 1–2 weeks code + operator-gated live rollout |
| Lane S S176 account consent (Part B: accountd ledger/API, BFF gate+preferences+unsubscribe/confirm, terms/privacy pages, nav links, email T8) | ≈ 12–18 days (~8–12 sprints); T8 parked until S151/S153 |
| ARM A0–A6 (if triggered) | 15–25 |
| **Full specified + roadmap scope (excluding ARM/optional)** | **≈ 70–120 sprints across 2027** (4–6 phases; parallel streams) |

## 8. Outcomes the Foundation is aiming for (2027)

1. **Legal & trustworthy:** company + IP + trademarks in place (S155), coherent licensing
   (S154), counsel-reviewed policies, official addresses/contacts (S151/S153), donations
   route (S156) and transparent ledger.
2. **A mature, reliable OS:** Lane V phases 1–3 closed (boot/update, installer/recovery,
   QA/CI, diagnostics, security/release ops, storage, device polish).
3. **More devices, by the community:** verified ASUS/Lenovo waves (W0–W1), a live
   compatibility registry + porting kit (S157) and a working contributor pipeline (S173),
   with OEM/Certified groundwork after S155.
4. **More games/apps:** sandboxed glibc guest runtime (S174) + SDK `device-glibc`; Qt/GTK
   runtime (G6); emulation policy + first wave (Lane Y E0–E1) — all without dirtying the
   musl-only PlayOS system.
5. **A public presence:** social footprint + community channels (S152/S172), News/Atom
   feed, official channels page, docs/skills up to date.
6. **Clear eyes on the future:** emulation E2/E3, Intel handhelds, desktop/NVIDIA decision,
   ARM watchlist — prioritised by the device value model and gates, not hype.

## 9. Related roadmaps and sources

- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/roadmap.md` (lane/sprint source of truth)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/device-roadmap.md` (device waves + value model)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-174.md` (glibc guest runtime) + [glibc-guest-runtime-roadmap.md](glibc-guest-runtime-roadmap.md)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/emulation-roadmap.md` (emulation/simulation) + [emulation-roadmap.md](emulation-roadmap.md)
- [arm-roadmap.md](arm-roadmap.md) (ARM64, watchlist)
- [playos-roadmap.md](playos-roadmap.md) + [playos-maturity.md](playos-maturity.md) (OS maturity detail)
- [STATUS.md](STATUS.md) (dashboard, pins, parked checks, next-up)

**Keeping this page current:** when a sprint closes, a gate clears, or a decision (D1–D9,
G-NVIDIA, G-ARM) is taken, update this page in the same change set as `STATUS.md`; the
detail roadmaps remain the source of truth. Re-score the device/emulation/ARM value models
quarterly (next review 2027-04).
