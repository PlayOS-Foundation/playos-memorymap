# 01 — Run host tests

> **trigger** "run the tests", "does it still build", and before every commit ·
> **last-verified** 2026-12-24 (test counts from `ctest -N`; all suites run on this host) · **danger** none

**Preconditions** — a Linux host with cmake, gcc, pkg-config, ALSA headers
(`libasound2-dev`). Nothing needs root. The compositor additionally needs wlroots 0.20:
see [`02-build-compositor-host.md`](02-build-compositor-host.md).

**Steps**

```sh
cd /home/nikmes/playos

# playos-init — PID 1, boot slots, security sandbox (12 tests)
(cd playos-init && cmake -B build -DBUILD_TESTS=ON && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-runtime — libplayos-trusted (2 tests)
(cd playos-runtime && cmake -B build && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-platform-api — stub backend gives 6 tests (desktop_shim is stub-only)
(cd playos-platform-api && cmake -B build -DPLAYOS_BACKEND=stub && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-compositor — 2 registered tests (gpu-select, perf-stats)
(cd playos-compositor && cmake -B build && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-shell — 21 pure-helper suites (needs libplayos + trusted IPC + vendored raylib)
(cd playos-shell && cmake -B build -DBUILD_TESTS=ON && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)
```

**Success signal**

```
100% tests passed, 0 tests failed out of 12    # playos-init
100% tests passed, 0 tests failed out of 2     # playos-runtime
100% tests passed, 0 tests failed out of 6     # playos-platform-api (stub)
100% tests passed, 0 tests failed out of 2     # playos-compositor
100% tests passed, 0 tests failed out of 21    # playos-shell
```

`playos-samples` has no ctest suites — verify them by building them and running the sample on a
device or emulator ([`05-verify-on-ally.md`](05-verify-on-ally.md)). The shell's host suites
cover pure models/helpers only; screen drawing and the event loop are still device-verified.

**Known failures**

- `security` test reports a **skip** for its seccomp half: the outer sandbox refuses
  `prctl(PR_SET_SECCOMP)` with `EACCES`. This is expected on hosts; the filter must be exercised
  in QEMU or on the device. Do not "fix" it by weakening the test.
- `cmake` fails on `wlroots` for the compositor → you are on Ubuntu 24.04 without
  `/opt/playos-deps`; use recipe 02.
- platform-api configure fails on missing `alsa/asoundlib.h` even for the stub backend.
- If platform-api reports fewer than 6 tests, the build tree was configured with a non-stub
  backend; `rm -rf build` and reconfigure with `-DPLAYOS_BACKEND=stub`.
- Shell tests do not configure or build until `libplayos` + the trusted IPC (`playos-runtime`)
  are discoverable; build those first (see [`02-build-compositor-host.md`](02-build-compositor-host.md)).

**Evidence** — paste the summary lines into the commit message body when a sprint accepts
on host. Hardware acceptance is a separate line ([`05`](05-verify-on-ally.md)).
