# playos-runtime — canonical protocol XML + trusted control client

> **module** `playos-runtime` · **install** `libplayos-trusted.a` + `include/playos-runtime/` +
> `share/playos/protocols/playos-v1.xml` · **language** C99 + CMake, static library ·
> **last-verified** 2027-01-02 · **contract** ADR-0002, `playos-spec/src/runtime-ipc.md`,
> `wayland-protocol.md` · **cost** ~1.3k tokens

## What it is

Two things, both for **trusted first-party components only**:

1. `protocols/playos-v1.xml` — the **canonical** private Wayland protocol. Every other copy
   (`compositor`, `shell`, refdistro) is a mirror that must stay byte-identical.
2. `libplayos-trusted` — a small client for `/run/playos/control.sock`, used by the shell,
   overlay, recovery and installer. Games never link it.

`src/trusted_control.c` is ~1.4k lines; 8 host test files (`test_trusted_control`, `test_profile_client`,
`test_bt_client`, `test_dev_client`, `test_eject_removable_client`, `test_hwpolicy_client`,
`test_store`, `test_verify`), plus the canonical IPC C sources pulled in from
`playos-refdistro/src/playos-init/ipc/`.

## Boundaries

- **Owns:** the Wayland XML's content, and the trusted request/response client.
- **Must never:** be linked into a game or `libplayos`; define the IPC framing (that is
  `playos-init/ipc/ipc.h`); be used from two threads without serialising (the helpers are
  documented not thread-safe).
- **Does not own:** the control socket's server side (init), the protocol's semantics (spec).

## Where it sits

```mermaid
graph LR
  RT[playos-runtime] -->|XML, via wayland-scanner| COMP[compositor]
  RT -->|XML| SHELL[shell]
  RT -->|XML| OVL[overlay]
  RT -->|libplayos-trusted| SHELL
  SHELL -->|control.sock| INIT[init]
  IPCP[playos-init/ipc] -.->|included at build| RT
```

## Entry points

- `src/trusted_control.c:42` — `send_and_recv()`: connect → send → recv → close per request.
- `src/trusted_control.c:112` — `send_only()`: fire-and-forget (Suspend, ShowOverlay,
  RollbackSlot, install events).
- `src/trusted_control.c:148` — `playos_trusted_register_shell()`: sends `ShellReady` and keeps
  the fd open as the persistent shell listener.
- `src/trusted_control.c:183` / `:721` — `playos_trusted_shell_poll[_json]()`: non-blocking event
  poll on that fd.
- `tests/test_trusted_control.c:37` — peer policy and socket ownership tests.

## Key files

| Path | Role |
|---|---|
| `protocols/playos-v1.xml` | **canonical** Wayland protocol (4 interfaces) |
| `include/playos-runtime/trusted_control.h` | public trusted client API (Doxygen) |
| `src/trusted_control.c` | implementation; one connection per operation except the listener |
| `tests/test_trusted_control.c` | gid/uid policy, socket mode `0660 root:playos-trusted`, cleanup |
| `CMakeLists.txt:9` | `PLAYOS_IPC_DIR` defaults to `../playos-refdistro/src/playos-init/ipc` |

## Interfaces

**Exposes** — the header, the static lib, the XML. Installed to `lib/`, `include/playos-runtime/`,
`share/playos/protocols/`.

**Consumes** — `/run/playos/control.sock` (hardcoded, `trusted_control.c:26`), the IPC framing
from `ipc.h`, and the sibling tree above at build time.

## Build, test, run

```sh
cd playos-runtime
cmake -B build && cmake --build build
ctest --test-dir build --output-on-failure     # 8: trusted-control profile-client hwpolicy-client eject-removable-client dev-client bt-client store verify
```

Requires `playos-refdistro/src/playos-init/ipc/` to exist; the build fails otherwise. That is the
first thing to check when a fresh clone will not configure.

## State and invariants

Stateless per call — no global state in this repo.

1. Socket path `0660 root:playos-trusted`, peer gid 1000 or uid 0 only.
2. Frame magic `"PLOS"` + LE length + JSON `"v":1` never changes.
3. Wayland interfaces are not renamed without bumping `version` and coordinating both consumers.
4. The library is trusted-only and never linked into games (`CMakeLists.txt:13-14`).

## Traps and known gaps

- The repo's `AGENTS.md` still says "protocol-only, no C implementation, `include/` empty" — it
  builds `libplayos-trusted` and ships a 308-line header. The memory map has flagged this since
  September; treat the code as authoritative.
- `CMakeLists.txt:9` hard-wires the IPC source path through a sibling repo, so this repo cannot
  build standalone.
- Most operations ignore their `fd` argument and open a fresh connection; only the listener
  functions use it. Opening a second connection before `QueryStatus` deadlocks the shell (see
  [`shell.md`](../shell/index.md)).
- After editing the XML: `playos-tools/tools/sync-playos-protocol.sh`, then `--check`
  (`G-015`).

## Where to change what

| Want to change | File |
|---|---|
| a Wayland interface/request | `protocols/playos-v1.xml`, then sync mirrors |
| a control request | `include/playos-runtime/trusted_control.h` + `src/trusted_control.c` |
| peer/socket policy | `tests/test_trusted_control.c` and init's server side |
| install paths | `CMakeLists.txt` |
| framing constants | `playos-init/ipc/ipc.h` (canonical, not here) |

## Read next

ADR-0002 (IPC transport) in [`../ADRS.md`](../../ADRS.md) ·
[`../02-architecture.md`](../../02-architecture.md) §IPC ·
[`../RECIPES/00`](../../RECIPES/README.md) → `10-add-gotcha` for recording a protocol trap
