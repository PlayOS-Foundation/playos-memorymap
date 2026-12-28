# Recipes

> **scope** runnable procedures for PlayOS · **last-verified** 2026-12-25 ·
> **source of truth** the scripts and Makefile they call · **cost** ~1k

A recipe is a procedure an agent can execute without thinking, not an explanation. Every
recipe has the same six fields, in this order:

```
Trigger        when to pick this recipe (the phrasing a user would use)
Preconditions  what must already be true
Steps          copy-pasteable, no placeholders except named arguments
Success signal the exact output that means it worked
Known failures what goes wrong, and what it means
Evidence       what to record (commit message, sprint doc, STATUS.md)
```

If you cannot run a step (needs hardware, needs root, destructive), the recipe says so
explicitly. Never leave a step that silently needs `sudo` or a ROG Ally.

| # | Recipe | Trigger |
|---|---|---|
| 01 | [Run host tests](01-run-host-tests.md) | "does it still build", "run the tests", before any commit |
| 02 | [Build the compositor on this host](02-build-compositor-host.md) | touching `playos-compositor`, wlroots errors |
| 03 | [Build and boot a QEMU image](03-build-qemu-image.md) | "build the image", "boot test", A/B pivot check |
| 04 | [Build and flash ROG Ally media](04-build-and-flash-ally.md) | "flash the device" — **destructive**, needs authorization |
| 05 | [Verify a change on the Ally](05-verify-on-ally.md) | "is it actually on the device", sprint acceptance |
| 06 | [Bump `versions.lock` pins](06-bump-versions-lock.md) | a component commit must reach the image |
| 07 | [Rebuild one stale package](07-rebuild-stale-package.md) | "I changed it and the image did not" |
| 08 | [Add a public API symbol](08-add-public-api-symbol.md) | extending `libplayos` |
| 09 | [Debug a black screen](09-debug-black-screen.md) | "screen is black", "game does not show" |
| 10 | [Add a gotcha entry](10-add-gotcha.md) | you burned an hour on something |
| 11 | [Write a sprint](11-write-a-sprint.md) | "spec a new sprint", "what shape is a sprint doc" |
| 12 | [Run a tag-driven release build](12-tag-driven-release.md) | "release a build", "tag a release", "why didn't CI build?" |
| 13 | [Use the dev companion](13-dev-companion.md) | "playos-dev", "hot-swap over SSH", "deploy to the Ally" |
| 14 | [Run the device farm](14-device-farm.md) | "test --all", "which devices are registered", "device is busy" |
| 15 | [Check and set the system clock](15-system-time.md) | "clock is wrong", "certificate not valid", status-bar time missing |
| 16 | [Verify a remote update, tamper and rollback on the Ally](16-device-internet-update.md) | "update the Ally over the internet", "cannot reach the update server" |
| 17 | [Export and use the PlayOS SDK](17-sdk-build.md) | "build a game with the SDK", "export-sdk", "pkg-config playos", "raylib framework" |
| 18 | [Implement a Stitch screen in the shell](18-stitch-to-shell.md) | "implement this Stitch screen", "match the Stitch design", "add an OpenXMB screen" |
| 19 | [Run benchmark workloads and regression compare](19-benchmark-regression.md) | "run the benchmark", "bench-full", "did performance regress?" |
| 20 | [Build and validate an SDL3 game on PlayOS](20-sdl3-game-validation.md) | "validate an SDL3 game", "playos_sdl bridge", "SDL_Init failed: Failed to create XKB context" |
| 21 | [Build the Taisei SDK port and PlayOS game bundle](21-taisei-sdk-port.md) | "build Taisei", "ports/taisei", "Taisei opens 800x600 windowed instead of fullscreen" |
| 22 | [Port an SDL3 game to PlayOS with the SDK](22-sdl3-porting.md) | "port an SDL3 game", "SDL3 porting playbook", "wire playos_sdl into an upstream game" |
| 23 | [Port a PSP/Vita raylib sample to PlayOS](23-port-psp-sample-to-playos.md) | "port this PSP sample to PlayOS", "same directory PlayOS build", "raylib sample ROG Ally" |

Adding a recipe: copy the six-field shape, verify the commands by running them, add the row
above, and bump this file's `last-verified`.

For the end-to-end distribution loop (build matrix → validation → pins → tag/release) start
with the `build-release` reference in the consolidated `playos-skills` repository
(`playos-skills/skills/playos/references/build-release.md`); the recipes below remain the
detailed procedures it routes to.
