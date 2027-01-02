# sinfallas/base-flutter

[![Docker Pulls base-flutter](https://img.shields.io/docker/pulls/sinfallas/base-flutter?style=flat&logo=docker&label=pulls&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Multi-Arch base-flutter](https://img.shields.io/badge/arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Non-Root 10001](https://img.shields.io/badge/user-10001%3A10001%20non--root-brightgreen)](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-base)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Offline--Ready%20%7C%20Read--Only-0db7ed)](https://github.com/tecno-consultores/qa-11x)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)

## Overview

`sinfallas/base-flutter` is a hardened, headless, non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) Flutter **QA-11X Rule Zero** runner built on `debian:trixie-slim`.

It is engineered specifically for fast, reproducible, air-gapped (`--network none --read-only`) Dart and Flutter quality assurance: formatting, static analysis, unit/widget tests, LCOV coverage, SQLite3 FFI tests, and mutation testing.

> Need interactive USB debugging on a physical Android phone? Use [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug).
> Need Android APK/AAB release builds and Fastlane Google Play publishing? Use [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder).

## Supported Tags and Architectures

| Tag | Flutter Version | Base OS | Architectures |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `3.50` | `3.50.4` | `debian:trixie-slim` | `linux/amd64`, `linux/arm64` |

## Preinstalled Toolchain

* **Flutter SDK `3.50.4`:** SHA-256 verified release archive on `linux/amd64` and commit-SHA pinned (`fd84ba6db81a704a5cc59ea539c3ecc244c930b3`) on `linux/arm64`, pre-cached with `--universal --linux` (`flutter_tester`, `sky_engine`).
* **QA & Static Analysis:** `dart format`, `dart analyze`, `flutter test --no-pub --coverage`, and `lcov`.
* **Mutation Testing:** Pre-activated `mutation_test` `1.8.1` via `/usr/local/bin/mutation_test` wrapper that preserves the caller's `PUB_CACHE=/pub-cache`.
* **Native FFI Libraries:** `libsqlite3-0`, `libsqlite3-dev`, `libglu1-mesa`.
* **Read-Only Compatibility:** `/opt/flutter` is `root:root` read-only (`a+rX`) with `/opt/flutter/bin/cache/lockfile -> /tmp/flutter.lockfile` and `/opt/flutter/bin/cache/flutter_version_check.stamp -> /tmp/flutter_version_check.stamp`.

## Environment Variables, Permissions, and HEALTHCHECK

| Setting | Default Value | Purpose |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Non-root runtime compatible with `-u "$(id -u):$(id -g)"` |
| `WORKDIR` | `/workspace` | Mount point for your Flutter project |
| `HOME` | `/tmp` | Writable home directory under `--read-only` rootfs |
| `FLUTTER_ROOT` | `/opt/flutter` | Pre-cached read-only Flutter SDK |
| `PUB_CACHE` | `/pub-cache` | Mountable `:ro` offline pub cache |
| `FLUTTER_SUPPRESS_ANALYTICS` | `true` | Disables Flutter CLI telemetry |
| `HEALTHCHECK` | `dart --version && test -x /opt/flutter/bin/flutter` | Interval `30s`, timeout `10s`, retries `3` |

## Quickstart

### 1. Warm up the offline Pub cache (online)

```bash
docker run --rm --restart=no \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  flutter pub get
```

### 2. Run air-gapped, read-only QA checks (offline)

```bash
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache:ro" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  bash -euo pipefail -c "
    dart format --output=none --set-exit-if-changed .
    dart analyze --fatal-infos --fatal-warnings
    flutter test --no-pub --coverage
    lcov --summary coverage/lcov.info
    mutation_test --help >/dev/null
  "
```

### 3. Generate CycloneDX SBOM from `pubspec.lock` (Trivy)

```bash
docker run --rm --restart=no --network none \
  -v "$(pwd):/workspace:ro" \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb \
  fs --format cyclonedx --output /workspace/bom.json /workspace
```

## Image Family

| Image | Role | Architectures |
| :--- | :--- | :--- |
| [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter) | Headless air-gapped QA-11X test, coverage & mutation runner | `linux/amd64`, `linux/arm64` |
| [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug) | Non-root interactive Android USB debugging (`flutter run`, ADB, Hot Reload) | `linux/amd64` |
| [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder) | Android APK/AAB release builds and Fastlane Google Play publishing | `linux/amd64` |

## Source Code, Author, and License

* **GitHub Repository:** [tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
* **Dockerfile:** [`Dockerfile-base`](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-base)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **License:** [MIT License (`MIT`)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
* **Third-Party Image Software Notice:** Preinstalled OS packages and Flutter/Dart tools (`Flutter SDK`/`Dart SDK`/`mutation_test` `BSD-3-Clause`, `lcov` `GPL-2.0-or-later`) remain governed by their respective upstream licenses. This image contains **no** Android SDK components. Executing this container imposes no copyleft obligations on your own source code or build artifacts.
