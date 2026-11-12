# 01 — Run host tests

> **trigger** "run the tests", "does it still build", and before every commit ·
> **last-verified** 2026-11-12 (all suites run on this host) · **danger** none

**Preconditions** — a Linux host with cmake, gcc, pkg-config, ALSA headers
(`libasound2-dev`). Nothing needs root. The compositor additionally needs wlroots 0.20:
see [`02-build-compositor-host.md`](02-build-compositor-host.md).

**Steps**

```sh
cd /home/nikmes/playos

# playos-init — PID 1, boot slots, security sandbox (6 tests)
(cd playos-init && cmake -B build -DBUILD_TESTS=ON && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-runtime — libplayos-trusted (1 test)
(cd playos-runtime && cmake -B build && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-platform-api — stub backend gives 3 tests (desktop_shim is stub-only)
(cd playos-platform-api && cmake -B build -DPLAYOS_BACKEND=stub && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)

# playos-compositor — 1 registered test (gpu-select)
(cd playos-compositor && cmake -B build && cmake --build build -j"$(nproc)" \
  && ctest --test-dir build --output-on-failure)
```

**Success signal**

```
100% tests passed, 0 tests failed out of 6     # playos-init
100% tests passed, 0 tests failed out of 1     # playos-runtime
100% tests passed, 0 tests failed out of 3     # playos-platform-api (stub)
100% tests passed, 0 tests failed out of 1     # playos-compositor
```

`playos-shell` and `playos-samples` have no host tests — verify them by building and, for the
shell, by booting an image ([`05-verify-on-ally.md`](05-verify-on-ally.md)).

**Known failures**

- `security` test reports a **skip** for its seccomp half: the outer sandbox refuses
  `prctl(PR_SET_SECCOMP)` with `EACCES`. This is expected on hosts; the filter must be exercised
  in QEMU or on the device. Do not "fix" it by weakening the test.
- `cmake` fails on `wlroots` for the compositor → you are on Ubuntu 24.04 without
  `/opt/playos-deps`; use recipe 02.
- platform-api configure fails on missing `alsa/asoundlib.h` even for the stub backend.
- If platform-api reports 2 tests, the build tree was configured with a non-stub backend;
  `rm -rf build` and reconfigure with `-DPLAYOS_BACKEND=stub`.

**Evidence** — paste the four summary lines into the commit message body when a sprint accepts
on host. Hardware acceptance is a separate line ([`05`](05-verify-on-ally.md)).
