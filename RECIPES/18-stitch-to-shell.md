# 18 — Implement a Stitch screen in the PlayOS shell

> **trigger** "implement this Stitch screen", "match the Stitch design", "add an OpenXMB screen", "translate Stitch to shell" ·
> **last-verified** 2026-12-19 (Sprint 78 playbook + Store/Settings) ·
> **danger** read-only on the device until the explicit hot-swap step; never edit Stitch secrets or commit generated HTML

**Preconditions** — the Stitch MCP server is configured (`~/.kimi-code/mcp.json`, project
`projects/7127596099266794835`), `playos-shell` builds on the host, and you have read
`playos-shell/docs/stitch-screen-contract.md` ([GitHub](https://github.com/PlayOS-Foundation/playos-shell/blob/main/docs/stitch-screen-contract.md))
plus `playos-shell/AGENTS.md`. For device verification the Ally dev image is reachable via
`playos-dev`.

**Steps**

1. **Fetch the design** with the Stitch MCP tool (`list_projects` → `list_screens` →
   `get_screen` / `download_file`). Use the canonical label from the contract map (e.g.
   `Login`, `Home`, `Game Library`, `Media`, `Store`, `Network`, `Settings`, `Boot Splash`).
   If the label has no shell screen yet, add it to the gap register in the contract doc —
   do not invent a non-navigable screen.
2. **Map tokens/components** from the Stitch Tailwind config using the contract table
   (`#06142E`→`XMB_BG_DEEP_*`, `#0B2550`→`XMB_BG_MID_*`, `#0D2448`→`XMB_GLASS_PILL_*`,
   `#38B6FF`→`XMB_GLOW_CYAN_*`, `#E6F2FF`→`XMB_FOCUS_*`, `#90CFFF`→`XMB_PRIMARY_*`; fonts
   Space Grotesk/Ubuntu/Space Mono → `RENDER_FONT_*`; CSS px → `xmb_font_scale(design_px, u)`
   with `u = H/720`; safe spacing → `XMB_SAFE_X/Y * u`; SVGs under `assets/xmb/...` via
   `shell_svg`, icons via `icon_registry`/`shell_icons`). Layout target is 1920×1080, not
   the 1280×884 Stitch canvas.
3. **Add the screen module** following the skeleton in the contract doc:
   `playos-shell/src/screen_<name>.c` with `screen_<name>_enter/update/draw` (plus `busy`/
   `hud_owns` if needed), render with `render_begin_frame(XMB_BG_DEEP_*)` +
   `xmb_draw_home_backdrop`/`xmb_draw_topbar` + `xmb_draw_hint_row` and SDF `render_*`
   primitives. Add `SCREEN_<NAME>` to `include/shell.h`, prototypes, `shell_switch_screen()`,
   main update/draw switches, `shell_perf_scene()` (`store` is already an example), debug
   route/aliases, and `shell_screen_state` + reset hook if mutable state is needed. B/EAST
   must always return to the logical parent.
4. **Wire data/behaviour** only as far as the sprint allows: placeholder screens use static
   fictional content and local toasts, no network/IPC/backend calls; preserve existing
   labels, values, keys and navigation for migrated screens (Settings keeps all five tabs,
   L1/R1 cycling, theme/accent behavior and persistence).
5. **Check wiring** from the shell repo:
   ```sh
   cd /home/nikmes/playos/playos-shell
   bash tools/check-screen-wiring.sh .
   cmake -B build -DBUILD_TESTS=ON && cmake --build build -j"$(nproc)"
   ctest --test-dir build --output-on-failure
   ```
   The wiring check must pass and list every `SCREEN_*` with enter/update/draw, scene, debug
   and state reset. To prove it catches drift, temporarily remove a case/debug route, run it
   (expect non-zero), then restore it.
6. **Build and verify the target shell** (Ally, shell-only hot-swap):
   ```sh
   cd /home/nikmes/playos/playos-refdistro
   make -C buildroot BR2_EXTERNAL="$PWD/br2-external" O="$PWD/output/ally" playos-shell-rebuild
   python3 /home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py \
     --host <ally-ip> deploy output/ally/target/usr/bin/playos-shell \
     --assets output/ally/target/usr/share/playos-shell/assets
   ssh root@<ally-ip> 'echo <debug-name> > /data/config/shell-debug-screen'
   python3 /home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py \
     --host <ally-ip> restart shell
   sleep 4
   python3 /home/nikmes/playos/playos-tools/tools/playos-dev/playos_dev.py \
     --host <ally-ip> shot --out /tmp/stitch-<name>.png
   tesseract /tmp/stitch-<name>.png stdout | sed '/^$/d'
   ```
   Boot Splash is an overlay skipped by debug overrides: remove the debug file, restart the
   shell, wait for `entering main loop` + ~0.25 s, trigger `shot`/`SIGUSR1` to capture it, then
   let it fade to the picker. Remove `/data/config/shell-debug-screen`, destroy any virtual
   pad, restart the shell and confirm the physical controller works.
7. **Update docs** in the same change set: `playos-shell/AGENTS.md` screen map/layout,
   the contract gap register, `playos-memorymap/MODULES/shell/` notes and `STATUS.md` if a
   sprint closes; update `playos-spec` in the sprint/Result and bump pins at close-out.

**Success signal** — `bash tools/check-screen-wiring.sh .` prints `OK: … enum screens wired
and state resets present`; host `ctest` is green (19/19); the Ally screenshot shows the
Stitch layout at 1920×1080 with no clipping, dead cards only where marked placeholder, and
B returns to the expected parent screen.

**Known failures**

- `check-screen-wiring.sh` reports a missing case/debug/scene/reset: the screen was added to
  one switch but not all of `shell_switch_screen`, update, draw, `shell_perf_scene` or
  `shell_debug_screen_override`; add the missing branch (or document the exception in the
  contract).
- Debug override shows Settings instead of the requested screen: the name is not in the
  explicit debug table (unknown names now log and leave the initial screen; check
  `PLAYOS_DEBUG_SCREEN`/file spelling and the aliases `login`, `media`, `game-library`).
- Store opens the old toast: both Home Store paths (`screen_home_update` tile A and
  `home_activate_sub` kind 0) must call `shell_switch_screen(s, SCREEN_STORE)`.
- Ally screenshot is stale/missing assets after deploy: deploy with `--assets` (SVG logo/icons
  live in the asset tree), then restart the shell.
- Boot Splash screenshot catches the picker: the hold is 1.8 s; capture after the new shell
  logs `entering main loop` within the hold window, not after deploy settles.

**Evidence** — commit per repo (`shell: implement <Stitch name> screen (S… )`), record host
`ctest` count, wiring-check output, debug-screen names, Ally screenshot paths/OCR in the
sprint Result, and update memory-map recipe/contract links and `versions.lock` pins at
close-out.
