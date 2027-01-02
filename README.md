# PlayOS memory map

> **scope** human door into the map · **last-verified** 2026-12-24 ·
> **source of truth** `playos-spec/` · **cost** ~1k tokens

A map of the PlayOS solution under `/home/nikmes/playos`: 14 independent git repositories
that together build a console-style Linux gaming OS for handhelds (primary target: ASUS ROG
Ally; QEMU/OVMF for development).

This repo is a **map, not a copy of the spec**. The spec says what the system must do; this
says where things are, what state they are in, how to run them, and which traps already caught
someone.

## Pick your door

| If you are… | Start at |
|---|---|
| an AI agent with a task | [`AGENTS.md`](AGENTS.md) — routing table, precedence, rules |
| a human, first day | [`ONBOARDING.md`](ONBOARDING.md) — 10 minutes, narrative |
| asking "what is done / what's next" | [`STATUS.md`](STATUS.md) |
| debugging something odd | [`INTENTS.md`](INTENTS.md) → [`08-gotchas.md`](08-gotchas.md) |
| wanting to run something | [`RECIPES/`](RECIPES/README.md) |
| wondering why it is built this way | [`ADRS.md`](ADRS.md) |

## The map at a glance

```
AGENTS.md        router for agents (precedence, intents, freshness contract)
STATUS.md        the only current state: sprints, pins, parked checks, next
INTENTS.md       symptom / question → the file that answers it
ADRS.md          22 architecture decisions and what they forbid
RECIPES/         copy-pasteable procedures (tests, images, flash, pins, API, debug)
01-overview      what PlayOS is, hardware, glossary
02-architecture  boot flow, process tree, IPC, storage, sandbox
03-repositories  the 14 repos and which owns what
04-build-and-test command quick reference
05-sprint-status chronological sprint log (evidence; not current state)
06-conventions   C99, naming, state, commits
07-security      trust zones, Landlock/seccomp, IPC boundary
08-gotchas       G-001… traps, indexed by symptom
09-next-steps    parked checks, follow-ups, the on-device validation loop
10-build-system  Stage A/B/C image build internals
tools/           check-map.sh (acceptance), token-audit.sh (cost)
```

## The three rules that matter

1. **Spec first.** `playos-spec/src/` wins over this repo and over any `AGENTS.md`. If the map
   is wrong, fix the map.
2. **Status lives in one place.** `STATUS.md`, never in a prose paragraph. `05` is a log.
3. **A trap someone already hit is worth 10k tokens of rediscovery.** Add a `G-###` entry when
   you burn an hour on something.

Repo-specific build and editing rules live in each repo's `AGENTS.md` (`playos-init` has none —
see `06-conventions.md`; this repo's router is [`AGENTS.md`](AGENTS.md)).

## License

Licensed under **CC BY 4.0** — see [`LICENSE`](https://github.com/PlayOS-Foundation/playos-memorymap/blob/main/LICENSE): for docs; scripts/tools and CSS are MIT (`LICENSE-CODE`).
