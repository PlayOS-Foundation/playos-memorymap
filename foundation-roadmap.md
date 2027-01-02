# PlayOS Foundation — consolidated roadmap

> **scope** one planning view for the PlayOS Foundation: every track, its state, recommended order/phases, owner gates, effort and open decisions — consolidating the spec roadmap plus the device, glibc-runtime, emulation, ARM and OS-maturity roadmaps ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/sprints/roadmap.md` (lanes/sprints) + the individual roadmaps linked in §9; this page is a map, not a new contract ·
> **cost** ~4k tokens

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
| **Done / shipped** | Platform MVP through S140 (boot, init, compositor, shell, Store client/worker, profiles, sandbox, A/B/rollback, installer/recovery, cloud saves, SDK, agent-native surface), Lane R public web S141–S150 + S158, licensing S154, memory-map health S171; live web `playos.dev` / `store.playos.dev` / `auth.playos.dev` |
| **Specified & implementation-ready (sprints exist)** | **Lane V** OS maturity S159–S168 (+ optional S169–S170; S162 needs S131); **Lane S** S151 (SES), S153 (addresses/contacts), S152 (FB/IG), S172 (multi-platform social + community channels); **Lane T** S155 (legal entity/IP/trademark), S156 (donations); **Lane U** S157 (device registry/porting/certification), S173 (community porting programme); **Lane X** S174 (sandboxed glibc guest runtime); **Lane Z** S175 (marketplace storefront maturity — live metadata rollout, app-kind taxonomy, extended metadata; specified 2027-01-02, live rollout operator-gated); optional **S131** crash diagnostics |
| **Roadmap only — no sprint yet** | **Lane Y** emulation/simulation (E0–E3, decisions D1–D9); **device waves** W0–W5/W-P in `device-roadmap.md` (need per-wave sprints); **ARM64** (`arm-roadmap.md`, A0–A6, triggered) |
| **Parked / watchlist** | S20 native media/browser (parked); S65→S66 profiling/HUD (optional); S140 microSD Ally HW evidence (parked); NVIDIA dGPU decision (W5); Steam/Proton (separate ADR); Switch/current-gen emulation (do-not-ship); Steam Deck 2, Legion Go Beam, 2027 refreshes (watchlist); ARM triggers |
| **Operator / legal gates open** | S155 entity/IP/trademark + counsel; S151 AWS SES; S152 Meta; S153 Cloudflare; S172 handles/DNS/Discord/GitHub; S156 funding route; S157 tier/mark + agreement; S173 GitHub/Discord/budget; S174 ADR-0028/signing/scope; emulation E0 policy/counsel; device-lab budget |

## 3. Tracks (consolidated)

| # | Track | Source | State | Next concrete action |
|---:|---|---|---|---|
| A | **Legal & foundation** (entity, IP, trademarks, counsel, terms) | S155 (S154 done, S153 contacts) | specified, operator/legal-gated | Owner starts incorporation/IP/trademark steps; gates S156, S157 marks, S154 review, emulation counsel, S174 ADR sign-off |
| B | **Identity, mail, website** (SES, official addresses, contacts, security.txt) | S151 → S153 (Lane R done) | specified, operator-gated | S151 code + Mailpit rehearsal now; live after AWS SES/DNS; S153 after S151 |
| C | **Social & community presence** (FB/IG pipeline, multi-platform, Discord/Discussions) | S152 → S172 | specified, operator-gated | S152 code → S172 code; owner claims handles + `_atproto` TXT + Discord/GitHub settings (S172-T1) |
| D | **OS maturity & polish** (boot/update, installer/recovery, QA/CI, diagnostics, security/release ops, storage, power/thermal/display/audio, i18n/a11y, store/library, networking/BT) | Lane V S131 → S159–S168 → optional S169–S170; [`playos-roadmap.md`](playos-roadmap.md) | specified, implementation-ready | Start **Phase 1: S131 → S159 → S160 → S161 → S162** |
| E | **Device support waves** | `device-roadmap.md` (value model; W0–W5, W-P) | roadmap (per-wave sprints to write) | **W0 ASUS ROG/Xbox Ally family** (Ally X → Xbox Ally/X → X20), then W1 Lenovo Legion; approve device-lab budget |
| F | **Device programme** (registry/tiers/conformance, community porters) | S157 + S173 | specified, operator/legal-gated (S157-T1, S173-T1) | S157 code (registry/porting kit/`playos device check`) now; S173 after S157-T3/T4/T6 + S172 + S156 |
| G | **Guest glibc runtime** (system stays musl; runtime package + compat root + SDK profile) | S174 (Lane X) G0–G6 + [`glibc-guest-runtime-roadmap.md`](glibc-guest-runtime-roadmap.md) | specified, implementation-ready; T1 gates | Owner approves ADR-0028/signing/Wayland-only scope; code G0–G2 now (contract, runtime build, init compat root) |
| H | **Emulation & simulation** (retro/PS1/PSP → PS2/GC/Wii/NDS/computers → PS3/Vita) | Lane Y + [`emulation-roadmap.md`](emulation-roadmap.md) | roadmap only; D1 (dedicated UI vs Shell-launched) open | Close **G-E0** (policy + counsel + spike + D1/D2); needs S174 (+ G6 Qt/GTK) for E2/E3 |
| I | **ARM64 support** | [`arm-roadmap.md`](arm-roadmap.md) A0–A6 | watchlist — not 2027 | Re-open only on a trigger (open-boot ARM handheld / SteamOS-on-Arm maturity / OEM case) + A0 budget |
| J | **Parked / optional** | S20, S65→S66, S140 Ally HW, S131 optional, Steam/Proton, NVIDIA | parked/optional | Re-evaluate with Lane V/S174 context; no action by default |
| K | **Marketplace storefront maturity** (live S149/S150/S158/S175 deploy + 24-app metadata backfill, app-kind taxonomy, `tags`/`age_rating`/`requirements`) | S175 (Lane Z) — spec working tree 2027-01-02 | specified, implementation-ready; live rollout S175-T8 operator-gated | S175 code after S174-T2/T6 (coordinate gpk/meta edits); operator authorises VPS deploy + backfill |

## 4. Recommended consolidated phases

Phases are **gated by owner actions and dependencies, not dates** (no date promises). Work
inside a phase runs in parallel across agents/streams; operator gates can start today.

### Phase 1 — Foundation truth & OS reliability (now → first wave)

- **Owner (parallel, start now):** S155 incorporation/IP/trademarks/counsel; S151 AWS SES;
  S152 Meta Business/Page/IG; S153 Cloudflare/DNS; S172 handle claiming + `_atproto` TXT +
  Discord/GitHub settings; S174-T1 ADR-0028/signing/scope; S157-T1 tier/mark approval;
  S173-T1 GitHub/Discord/budget; device-lab budget (W0/W1 units).
- **Agent code:** **Lane V Phase 1** (S131 → S159 → S160 → S161 → S162); **S174 G0–G2**
  (ADR/contract, glibc runtime build/package, init compat root); **S157 code** (registry,
  `PORTING.md`, `playos device check`, devices page, honest initial entries); **S151 /
  S152 / S172 / S173** code; **S153 code**; **W0 device work** (Ally X, Xbox Ally/X, X20);
  **S175 (Lane Z)** storefront code after S174-T2/T6.
- **Exit:** first OS maturity phase green; S174 compat root launches a glibc guest;
  S157 registry live; social/email live where credentials exist; W0 devices Verified.

### Phase 2 — OS maturity, guest runtime, device waves W1, legal/funding

- **Lane V Phase 2–3** (S163–S168; S169/S170 optional); **S174 G3–G5** (SDK
  `device-glibc`, Store runtime provisioning, evidence); **device W1** (Lenovo Legion Go
  S/Go 2/Go); **W2** (MSI Claw A8, Nitro Blaze, Intel PC + generic AMD desktop) starting;
  **S156 donations** + **S157 Certified/OEM groundwork** once S155 is in place;
  **S173 programme live** (wishlist, `/porting`, adopt issues, contributors); S153/S172
  live with contacts/social.
- **Exit:** Lane V Phase 3 done; S174 G0–G5 closed; first community profiles merged;
  W1 Verified; funding route live (if chosen).

### Phase 3 — Platform reach: desktop promise, Steam Deck, Qt runtime, emulation E0–E1

- **Device W2 finish + W3 Steam Deck** (+ desktop/Steam-Machine path); **S174 G6** decision
  and build: **Qt/GTK runtime** and **Xwayland** decision; **Lane Y E0** (emulation policy +
  counsel + spike + D1/D2 decisions) and **E1** (retro/PS1/PSP, Store “Emulation”);
  optional **S169/S170**; re-evaluate **S20** parked media/browser.
- **Exit:** Intel PC/AMD desktop validated; Steam Deck community tier; Qt runtime available
  (G6); emulation E1 live in Store with policy approved.

### Phase 4 — Expansion: Intel handhelds, E2 emulation, OEM, ARM watch

- **Device W4** (MSI Claw 8 AI+/7 AI+/8 EX AI+, Predator Atlas 8, OneXPlayer 3) gated on
  kernel/Mesa readiness; **W5 decision**: NVIDIA dGPU ADR + Steam Machine/desktop console;
  **Lane Y E2** (PS2/GC/Wii/NDS/retro computers) on S174 + Qt; **S157 Certified** OEM
  conversations; **ARM A0** only if a trigger fires (1–2 sprint spike, board budget).
- **Exit:** Intel handhelds Verified; NVIDIA decision recorded; E2 live; first Certified
  candidate (if any OEM agreement).

### Phase 5 — Optional / future

- **Lane Y E3** (PS3/Vita bring-your-own-firmware, advanced tier); ARM A1–A6 if triggered;
  Steam/Proton/PC-emulator separate ADR; **W5** NVIDIA implementation if approved;
  watchlist devices (Steam Deck 2, Legion Go Beam, 2027 refreshes); new feature bets.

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
  E0 --> E1 --> E2 --> E3["Emulation E3 PS3/Vita"]
  V1["Lane V Phase 1 S131→S162"] --> V2["Lane V Phase 2–3 S163–S168"]
  W0["Device W0 ASUS"] --> W1["W1 Lenovo"] --> W2["W2 AMD + desktop"] --> W3["W3 Steam Deck"] --> W4["W4 Intel"] --> W5["W5 NVIDIA decision"]
  TRG["ARM trigger"] --> A0["ARM A0 spike"] --> A1["ARM A1–A6"]
```

## 6. Owner gates and open decisions (one list)

| Gate / decision | What the owner does | Unblocks |
|---|---|---|
| **G-Legal (S155)** | Incorporate (Cyprus Ltd), IP assignment, trademark filings (word/logo + Verified/Certified), counsel review (terms/privacy/CLA/commercial licence/emulation policy/loan agreement) | S156, S157 marks, S154 legal review, S174 ADR sign-off, emulation G-E0, S173 loans |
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
