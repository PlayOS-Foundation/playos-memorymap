# 08 — Add a public API symbol

> **trigger** extending `libplayos`, adding a platform API function ·
> **last-verified** 2026-11-12 (rules from `playos-platform-api/AGENTS.md` + ADR-0001) ·
> **danger** none locally; ABI is permanent

**Preconditions** — the symbol is specified in `playos-spec/src/platform-api.md` first. The
public ABI is frozen at `PLAYOS_API_VERSION 1`; SONAME is `libplayos.so.0`. Games are the only
consumer and you cannot break them.

**Steps**

1. Spec first: add the signature, semantics and error codes to
   `playos-spec/src/platform-api.md`, then the sprint doc. Commit in `playos-spec`.
2. Header: declare in `playos-platform-api/include/playos/playos_<area>.h` with
   `PLAYOS_API` visibility, `extern "C"` guard, and a Doxygen block (`@brief`, `@param`,
   `@return`, `@note`).
3. Implement in `src/playos_<area>.c`. Return `playos_result_t`; never raw `errno`; never
   `abort()`/`exit()`; no allocation in the hot path (input poll, audio write).
4. Internal helpers use the `playos__` prefix. Backends: `src/backends/backend_stub.c`
   (host/dev) and `backend_evdev.c` (device) — implement in both or the stub diverges.
5. Bump `PLAYOS_API_VERSION` in `playos.h` for any additive change.
6. Test: add or extend `tests/test_<area>.c` and register it in `tests/CMakeLists.txt`
   (the stub-only tests sit behind `PLAYOS_BACKEND STREQUAL "stub"`).
7. Commit per repo (`api: <imperative>`), then bump the pin if the image consumes it
   ([`06-bump-versions-lock.md`](06-bump-versions-lock.md)).

**Success signal**

```sh
cd playos-platform-api && cmake -B build -DPLAYOS_BACKEND=stub && cmake --build build
ctest --test-dir build --output-on-failure        # 100% passed
nm -D --defined-only build/libplayos.so.0 | grep <new_symbol>
```

**Known failures**

- Forgetting `PLAYOS_API` → the symbol is not exported and games cannot link. `nm -D` is the check.
- Changing an existing signature instead of adding a new function → breaks every game; needs an
  ADR and a SONAME decision.
- Adding a device-only backend call without a stub → the host tests stop building.
- Removing a symbol: deprecate with `PLAYOS_DEPRECATED`, never delete inside version 1.

**Evidence** — `nm -D` line, ctest summary, spec commit SHA, and the pin bump in
`playos-refdistro`.
