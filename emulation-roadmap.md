# Emulation and simulation support — roadmap

> **scope** emulator/simulator support and adoption on PlayOS: legal floor, open integration decision (D1), technical enablers, target-system waves E0–E3, distribution, effort, gates ·
> **last-verified** 2027-01-02 · **source of truth** `playos-spec/src/emulation-roadmap.md` (`https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/emulation-roadmap.md`), `playos-spec/src/sprints/Sprint-174.md` (glibc guest runtime), `package-format.md`, `security-model.md`, `licensing.md` ·
> **cost** ~2.6k tokens

## Status (2027-01-02)

**Roadmap only — no sprint, no implementation.** Created after the owner asked for a
roadmap for emulator/simulator support and adoption; **the “how” is deliberately open**
(dedicated emulator UIs vs launching games from the PlayOS Shell vs a hybrid — decision
**D1** after the E0 gate). Full document:
[`playos-spec/src/emulation-roadmap.md`](https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/emulation-roadmap.md).

## Legal floor (hard rules — gate E0, before anything ships)

- **Emulators themselves are legal** (Sony v. Connectix/Bleem; EU Software Directive).
  **The illegal part is content/DRM.**
- **Never** bundled, uploaded, linked or downloaded by PlayOS: commercial ROMs/ISOs,
  console BIOS/firmware (PS1/PS2 BIOS, PS3 PUP, PSP/Vita firmware), encryption keys/
  decryption tools, preloaded ROM packs, “free games”.
- **Do-not-ship:** Nintendo Switch and current-gen consoles (Sep 2026 court ruling on
  Switch “circumvention devices”; Nov 2026 DMCA sweep removing 200+ Switch emulator
  projects). 3DS = high-risk pending review.
- **User-supplied firmware/BIOS** import UX (user dumps from own hardware; never download
  Sony firmware); prefer open replacements (**OpenPS2BIOS**, Oct 2026). PPSSPP needs no
  BIOS.
- **Trademarks:** nominative use only (“PPSSPP — PSP emulator”); no Sony/Nintendo/
  PlayStation logos or product names in PlayOS naming/Store/marketing; attribution line
  (“not affiliated with or endorsed by”).
- **Licences (S154):** per-core checklist — GPL/LGPL/MIT/zlib allowed, exclude
  non-commercial cores; notices + source offer in packages/`THIRD_PARTY_*`;
  `check-license.sh`/`make legal-info`.
- **Store:** curated **emulator allowlist** (no publisher uploads of emulators/ROMs/
  BIOS/firmware); “Emulation” category; “PlayOS does not include games, ROMs or console
  firmware” disclaimers; takedown/abuse runbook (`abuse@playos.dev` once S153).
- **Optics:** no ROM links/preloads/“10,000 games”; legal test content only in tests/CI
  (ESA/Anbernic Oct 2026 “Notorious Market” precedent); S155 counsel review.

## Decision D1 — integration model (left open)

| Option | What | Pros | Cons / needs | Effort |
|---|---|---|---|---|
| **A. Dedicated emulator UIs** | emulator (RetroArch, PPSSPP, …) is a fullscreen PlayOS app launched from Library; own menus manage ROMs/cores | smallest shell change; emulator-native UX; overlay/OSK/controller still work via Wayland | no per-game Library tiles; ROM management inside each emulator; controller-only UX depends on emulator UI | low (packaging + launch + sandbox path) |
| **B. PlayOS Shell front-end** | PlayOS scans the user’s ROM library, shows per-game tiles, launches core/emulator with the ROM | best console UX (one Library, uniform saves/cloud/screenshots) | scanner/importer, metadata/art licensing, runner/libretro frontend, `execl` **argv**/manifest `args` (init currently passes none), ROM-folder Landlock allowlist, per-game settings | medium–high (4–6) |
| **C. Hybrid** | A first, optional quick-launch tiles later (or vice-versa) | ship fast, converge later; E1 systems get tiles first | two UX paths | medium |

**D1 criteria:** controller-only UX, time-to-first-release, maintenance, legal surface (the
Shell must never look like a ROM/piracy manager), saves/cloud, Store/publisher exposure.
**Related decisions:** D2 distribution (Store opt-in “Emulation” pack vs image bundle —
recommendation Store only), D3 E1 system list, D4 dual-screen/touch (NDS/3DS), D5
firmware/BIOS import UX, D6 save-state cloud sync, D7 allowlist/takedown governance, D8
Xwayland scope (some emulators need it), D9 packaging/community budget.

## Target-system waves

| Wave | Systems | Emulator candidates (2027) | Risk | Runtime/needs |
|---|---|---|---|---|
| **E0** policy + enablers + spike | — | — | — | policy/allowlist/test pack/counsel; prototype RetroArch + PPSSPP (musl-native vs S174 glibc runtime); hotkey/controller design; ROM library + scoped sandbox allowlist; D1/D2 brief |
| **E1** retro + handheld | NES/SNES/GB/GBC/GBA/MD/MS/PCE/NeoGeo/arcade subset; **PS1**; **PSP** | RetroArch + open cores; DuckStation/Beetle PSX; **PPSSPP** | low | musl-native RetroArch/PPSSPP if spike proves it (else S174 runtime); controller mappings + hotkeys; ROM import; save/state dirs; Store Emulation category + notices; Ally 60 fps targets |
| **E2** 6th/7th gen + computers | **PS2**, **GameCube/Wii**, **NDS**, Dreamcast/Saturn, DOSBox, ScummVM, C64/VICE, Amiga/UAE, ZX, MSX, Atari | PCSX2 (+OpenPS2BIOS), Dolphin, melonDS, Flycast/Mednafen, DOSBox-X, ScummVM, VICE, FS-UAE | low–medium | **S174 glibc runtime + G6 Qt/GTK runtime**; D4 dual-screen/touch for NDS; perf/TDP profiles; metadata/art licences; BIOS import UX |
| **E3** advanced (BYO firmware) | **PS3**, **PS Vita** | **RPCS3**, **Vita3K** | medium (firmware, patents, perf) | user-dumped firmware import (no downloads), Qt runtime, heavy perf, clearly-labelled advanced/community tier |
| **Not supported** | Switch/current-gen; anything with bundled firmware/ROMs/keys | — | do-not-ship | revisit only on a major legal change |
| **Separate track** | Steam/Proton/Wine; PC emulators (86Box/PCem) | — | — | separate ADR/sprint |

## Technical enablers and gaps

| Area | Need | PlayOS today | Work |
|---|---|---|---|
| Runtime | SDL/GL (RetroArch/PPSSPP), Qt (PCSX2/RPCS3/Vita3K/DuckStation/Dolphin), some X11 | musl only; S174 glibc runtime (specified); no Qt/GTK, no Xwayland | E0 spike musl-native; **S174 + G6 Qt/GTK runtime**; D8 Xwayland |
| Input | controller mapping, hotkeys (save/load state, fast-forward, reset, quit) without clashing with reserved SYSTEM/QUICK; keyboard/mouse for computers | controller-first shell; reserved buttons consumed at compositor seat; no hotkey layer | emulator hotkey layer designed around reserved buttons; per-system defaults + remap; OSK/USB kbd |
| Display | integer scaling/aspect, shaders/CRT, 60 Hz timing, rotation; NDS dual screen | 120 Hz VRR panel; touch on Ally; single-output | emulator-side scaling; optional refresh control; D4 dual-screen |
| Audio | low-latency ALSA | ALSA only (no Pulse/PipeWire) | verify RetroArch/PPSSPP ALSA path/latency |
| Storage/library | ROM library (internal/microSD), import, saves/states, cloud | `/data` profiles, microSD S140, cloud saves S127; sandbox denies other `/data` | library layout + scoped Landlock rule; importer; state dirs; optional cloud sync; storage UI |
| Shell integration | per-game tiles, launch with args/core, menu | single foreground app; `execl` **no argv**; overlay/OSK via Wayland | depends on D1; quick-launch/args = small manifest+init change |
| Performance | 60 fps targets, TDP profiles | S125/S98/S161 | per-system perf profiles + benchmark |
| Packaging/Store | emulator packages + cores + runtime deps, allowlist, notices | gpk `game` (+ S174 `runtime`); no allowlist/category | allowlist rules, packages with licences/source offer, auto-provision runtime (S174 flow) |
| Testing | legal content only | none | open-licensed homebrew/free demos, OpenPS2BIOS, synthetic ROMs; QEMU + ROG Ally; zero copyrighted content in repo/CI |

## Distribution and adoption

- **No emulators in the install image** — opt-in Store packages in an “Emulation” category
  (curated allowlist; runtime deps via S174; GPL notices/source offer; no ROM/BIOS
  uploads). Dev images may offer an open-licensed demo pack.
- **Bring-your-own-content UX:** documented ROM folders (internal/microSD), USB import,
  firmware/BIOS import with legal notice, open homebrew/test pack, no download features.
- **Adoption levers:** Emulation category + “works on PlayOS” system list; community
  tested/verified lists (S173 — no copyrighted assets); controller presets; save-state and
  cloud saves; perf profiles; gallery/screenshots; guides on playos.dev; launch awareness
  via S172 (approved posts); community packaging/verification via S173.
- **Metrics:** systems/packages live, installs, controller-only playability, 60 fps on
  Ally, crash-free, legal incidents (target zero), community contributions, Store ratings.

## Effort, gates, risks

| Workstream | Effort (sprints) | Depends on |
|---|---:|---|
| W1 policy & legal (`emulation-policy.md`, allowlist/rules, notices, test pack, takedown runbook) | 1–2 | S154, S155 |
| W2 E0 spike/enablers (RetroArch/PPSSPP builds, hotkey/controller design, library+sandbox, `args`, D1/D2 brief) | 1–2 | S174 spec |
| W3 emulator packaging + Store category + runtime deps | 2–3 | W1, S174 |
| W4 library/import + Shell integration | A 1–2 · B 4–6 | D1 |
| W5 E1 release | 2–3 | W1–W4 |
| W6 E2 release (Qt emulators, computers, dual-screen, firmware import) | 4–6 (+ G6 4–8) | S174, G6 Qt runtime |
| W7 E3 release (RPCS3/Vita3K, firmware import, advanced tier) | 3–5 | W6 |

**Order of magnitude:** E0 + E1 ≈ **8–12 sprints** after S174 (partly parallel); E2
+8–12 (incl. Qt runtime); E3 +4–8.
**Gates:** G-E0 policy approved (S155 counsel) + spike report + D1/D2 decisions; G-E1 first
wave legal + controller-only + Store category; G-E2 Qt runtime + library; G-E3 advanced
firmware platforms.
**Risks:** legal/DMCA (no Switch/firmware/ROMs; allowlist; takedown runbook; counsel),
piracy optics (no preloads/links; legal test content), GPL/non-commercial core compliance,
Qt/X11 dependency (S174 + G6), reserved-button/hotkey conflicts, NDS dual-screen gap,
Ally performance, sandbox weakening for ROM folders (scoped rule only), metadata/artwork
copyright, scope creep (Steam/Proton separate).

## Related

- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/emulation-roadmap.md` (full roadmap)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/sprints/Sprint-174.md` (glibc guest runtime; G6 Qt/GTK/Xwayland follow-ups)
- `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/device-roadmap.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/package-format.md`, `https://github.com/PlayOS-Foundation/playos-spec/blob/main/src/security-model.md`
- Local: [STATUS.md](STATUS.md), [glibc-guest-runtime-roadmap.md](glibc-guest-runtime-roadmap.md), [RECIPES/10-add-gotcha.md](RECIPES/10-add-gotcha.md)
