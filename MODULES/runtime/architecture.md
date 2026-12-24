# playos-runtime — architecture

> **scope** how `libplayos-trusted` is put together — layers, control flow, ownership, and the invariants that shape it · **last-verified** 2026-12-24 (counts and profile/download additions; structure from the 2026-11-12 read) · **source of truth** `playos-runtime/src/trusted_control.c`, `protocols/playos-v1.xml`, `include/playos-runtime/trusted_control.h` · **cost** ~1.5k tokens

This page goes one level below [index.md](index.md): the *shape* of the code, why it is shaped
that way, and where that shape will crack first. It does not restate boundaries or entry points.

## Three layers, one library

`playos-runtime` is a single static library built from three sources that live in two repos:

1. **The contract** — `protocols/playos-v1.xml`, the canonical Wayland protocol (4 interfaces).
   This repo owns its content; the compositor, shell and overlay consume copies that must stay
   byte-identical (sync via `playos-tools/tools/sync-playos-protocol.sh`, `G-015`).
2. **The client** — `src/trusted_control.c` (749 lines) plus its public header. This is the only
   C this repo owns; it talks to `/run/playos/control.sock`.
3. **The vendored framing** — `ipc_framing.c` / `ipc_client.c` / `ipc.h`, pulled from
   `playos-refdistro/src/playos-init/ipc/` via `CMakeLists.txt:9` (`PLAYOS_IPC_DIR`). The repo
   does **not** define the wire format and cannot build standalone: configure fails without the
   sibling tree present.

```mermaid
graph TD
  XML[playos-v1.xml] -->|wayland-scanner| CONS[compositor / shell / overlay]
  HDR[trusted_control.h] --> CLIENT[trusted_control.c]
  IPC[playos-init/ipc framing + client] --> CLIENT
  CLIENT -->|connect| SOCK["/run/playos/control.sock"]
  SOCK --> INIT[playos-init server]
```

## Control flow — request/response

Almost every operation is **connect → send → recv → close**, centralised in one helper
`send_and_recv()` (`src/trusted_control.c:43`). A caller fills a `playos_ipc_message`, calls the
helper, frees the message, and returns 0/-1.

```mermaid
sequenceDiagram
  participant S as shell
  participant C as trusted_control
  participant I as init
  S->>C: launch_game(fd, game_id)
  C->>C: snprintf JSON fields
  C->>C: send_and_recv(msg)
  C->>I: connect + send
  I-->>C: recv reply
  C->>C: error-check + free
  C-->>S: 0 or -1
```

- `send_and_recv()` (`:43`) opens a **fresh** connection per call, so callers ignore their `fd`
  argument — see the repeated `(void)fd` at `:221`, `:310`, `:415`.
- The error check at `:76-92` rejects only `Error`, `LaunchGameError`, `ApplyUpdateError`; the
  helper returns `0` at `:95`. Any other `*Error` reply falls through as success (see
  [issues.md](issues.md) RT-02).
- `send_only()` (`:113`) is the fire-and-forget twin: connect, send, close, no reply. Used for
  Suspend, ShowOverlay, RollbackSlot and the install-event relays.

## Control flow — persistent listener

Two functions break the connect-per-call rule:

- `playos_trusted_register_shell()` (`:148`) sends `ShellReady`, then **keeps** the connection
  open as the shell's listener; the caller owns that fd for the process lifetime.
- `playos_trusted_shell_poll()` (`:184`) and `playos_trusted_shell_poll_json()` (`:722`) flip the
  fd to `O_NONBLOCK` (`:191-193`, `:728-730`) and `recv` one event.

The two poll functions diverged: `shell_poll` frees the parsed message (`:212`); `shell_poll_json`
returns `1` at `:748` **without** freeing — a per-event leak on the shell's install/update loop
([issues.md](issues.md) RT-01).

## State machines / lifecycles

There is no global state in this repo; each call is stateless. The only lifecycle worth tracking
is the **listener fd**:

```
register_shell → fd open (caller-owned)
   → shell_poll[_json] per event (non-blocking, never reconnects)
   → disconnect at shutdown
```

Everything else is a single exchange. `prepare_install` and `start_installer_target` are
*synchronous on purpose* (`:434-435`, `:652-653`): the shell must not show a progress screen
until init confirms the target is installable.

## Concurrency and ownership

- **Single-threaded by contract** — the header documents the helpers as not thread-safe. Two
  threads must serialise.
- **Caller owns the listener fd**; the library never closes it in the poll path.
- **Message buffers are caller-stack** (`char extra[256]` etc.), freed with
  `playos_ipc_message_free()` — the *free-on-every-path* rule, which `:748` violates.

## Invariants that shape the design

1. Frame magic `"PLOS"` + LE length + JSON `"v":1` — owned by `ipc.h`, never touched here.
2. Socket is `0660 root:playos-trusted`; peer gid 1000 or uid 0. Trusted-only, never a game.
3. Wayland interfaces are not renamed without bumping `version` and syncing every consumer.
4. `0 = success, -1 = error` everywhere — the contract at `trusted_control.h:130-132` that two
   `*Error` replies currently break.

## Where this design will bend

- **Hand-built JSON** — eight `snprintf` calls splice raw `%s`; no escaping, six skip the truncation check (see [issues.md](issues.md) RT-03/RT-04).
- **Dead surface** — `playos_trusted_connect()` (`:135`) and `playos_trusted_disconnect()` (`:141`) are unused; the `fd` arg is ignored nearly everywhere, masked by `-Wno-unused-parameter` (`CMakeLists.txt:33`).
- **String-constant duplication** — event literals re-declared (`trusted_control.h:40-52`) plus hardcoded `"ApplyUpdate"` (`:609`) / `"ApplyUpdateError"` (`:87`).
