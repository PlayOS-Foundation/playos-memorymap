# Onboarding — 10 minutes

> **scope** human narrative for a first day · **last-verified** 2026-11-12 ·
> **source of truth** `playos-spec/` · **cost** ~1k tokens
>
> Agents: start at [`AGENTS.md`](AGENTS.md) instead — it routes by task. This page is the story.

## What you are looking at

`/home/nikmes/playos` is not a repository. It is 14 independent git repositories that together
build **PlayOS**, a console-style Linux gaming OS for handhelds: UEFI → EFI-stub kernel →
`playos-init` (PID 1) → `playos-compositor` (Wayland) → `playos-shell` (controller UI) →
games as unprivileged, sandboxed processes.

Primary hardware is the **ASUS ROG Ally (2023)**. Development and CI run on **QEMU/OVMF**. An
Intel PC target and a minimal SDK emulator target also exist.

## The five ideas that explain the code

1. **Immutable image, writable data.** `/` is a read-only squashfs; `/data` is ext4 and survives
   A/B updates. Persistent state must never live in the image.
2. **PID 1 supervises everything.** `playos-init` never exits on child failure; the compositor
   must not exit; the shell survives game transitions.
3. **Games are untrusted.** uid 1001, Landlock default-deny, seccomp deny-list,
   `NO_NEW_PRIVS`. They get `libplayos` and nothing else.
4. **Two wire contracts.** `playos-init/ipc/ipc.h` (framed JSON over Unix sockets) and
   `playos-runtime/protocols/playos-v1.xml` (private Wayland protocol). Every other copy is a
   mirror.
5. **Spec first.** A feature exists as a sprint doc before it exists as code. The spec repo
   outranks every other document.

## Read in this order

1. [`01-overview.md`](01-overview.md) — vocabulary and hardware (~1k tokens)
2. [`02-architecture.md`](02-architecture.md) — boot, processes, IPC, storage, sandbox (~1.5k)
3. [`03-repositories.md`](03-repositories.md) — which repo owns what (~1k)
4. [`STATUS.md`](STATUS.md) — what is done, parked, next (~1.5k)
5. [`04-build-and-test.md`](04-build-and-test.md) + one recipe — how to run things (~1k)
6. [`ADRS.md`](ADRS.md) — the decisions you must not casually reverse (~1k)

That is ~7k tokens, not the ~34k the previous 10-file reading path cost. `05-sprint-status.md`
and `08-gotchas.md` are deliberately **not** on this path: open them by grep, for one sprint or
one symptom.

## Your first real change

1. Pick the repo with [`03-repositories.md`](03-repositories.md).
2. Read its `AGENTS.md` and the owning sprint in `playos-spec/src/sprints/`.
3. Run its host tests **before** editing — [`RECIPES/01`](RECIPES/01-run-host-tests.md).
4. Make the smallest correct change; update the spec in the same change set.
5. If the image consumes it, bump `versions.lock` — [`RECIPES/06`](RECIPES/06-bump-versions-lock.md).
6. If it names hardware acceptance, plan the on-device loop — [`RECIPES/05`](RECIPES/05-verify-on-ally.md).
   A green host build is not acceptance.

## If something already looks wrong

It probably is: several repo `AGENTS.md` files predate September 2026, and this map's own
history includes a status file that contradicted itself. The precedence rule is in
[`AGENTS.md`](AGENTS.md) §1 — when the map disagrees with the spec, `versions.lock`, or the
code, the map is wrong. Fix it in the same commit.
