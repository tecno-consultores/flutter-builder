# flutter-builder & sinfallas/base-flutter

[![Docker Pulls flutter-builder](https://img.shields.io/docker/pulls/sinfallas/flutter-builder?style=flat&logo=docker&label=flutter-builder%20pulls&color=blue)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Docker Pulls base-flutter](https://img.shields.io/docker/pulls/sinfallas/base-flutter?style=flat&logo=docker&label=base-flutter%20pulls&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Multi-Arch base-flutter](https://img.shields.io/badge/base--flutter-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-flutter)
[![License: GPL-2.0-only](https://img.shields.io/badge/License-GPL--2.0--only-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)

## 1. Purpose and Technical Summary

This repository maintains two complementary Flutter Docker images:

1. **`sinfallas/flutter-builder`** ([`Dockerfile`](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile)): Android APK/AAB release builder with OpenJDK 21, Android SDK 36, NDK 28, Gradle 9, Flutter, and Ruby Fastlane for Google Play publishing (`linux/amd64`).
2. **`sinfallas/base-flutter`** ([`Dockerfile-base`](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-base)): Lightweight, headless, non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) **QA-11X Rule Zero** runner engineered for offline `--network none --read-only` unit/widget testing, coverage, and mutation testing.

## 2. Supported Tags and Architectures

| Image | Tags | Base OS & Flutter | Architectures | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `sinfallas/base-flutter` | `latest`, `stable`, `3.50` | Debian `trixie-slim` + Flutter `3.50.1` (`USER 10001:10001`) | `linux/amd64`, `linux/arm64` | Headless air-gapped QA-11X test/coverage/mutation runner |
| `sinfallas/flutter-builder` | `latest` | Ubuntu `26.04` + Flutter `3.47.9` + Android SDK `36` + Fastlane | `linux/amd64` | Android APK / AAB release builds and Google Play publishing |

## 3. Preinstalled Toolchains

### `sinfallas/base-flutter` (`Dockerfile-base`, Non-Root QA-11X)
* **SDK & Test Engine:** Flutter `3.50.1` (SHA-256 verified tarball on `amd64`, commit-SHA pinned `ae9b586f34a8443573f82ef57c3bf914a908cbf7` on `arm64`), `flutter_tester` and `sky_engine` pre-cached (`--universal --linux`).
* **QA & FFI Libraries:** `dart format`, `dart analyze`, `flutter test --no-pub --coverage`, `lcov`, `libsqlite3-0`, `libsqlite3-dev`, and pre-activated `mutation_test` (`/usr/local/bin/mutation_test`, preserving caller `PUB_CACHE=/pub-cache`).
* **SBOM (`pubspec.lock`):** Generated directly with Aqua Trivy (`trivy fs --format cyclonedx --output bom.json .`).

### `sinfallas/flutter-builder` (`Dockerfile`, Android Release Builder)
* **OS & SDKs:** Ubuntu `26.04`, OpenJDK `21`, Gradle `9.7.1` (+ wrapper `9.3.1`), Android SDK API `36` (Build Tools `36.0.0`), NDK `28.2.13676358`, CMake `3.22.1`, Flutter `3.47.9`, Ruby + Fastlane.

## 4. Environment Variables, Permissions, and HEALTHCHECK (`base-flutter`)

| Setting | Default Value | Description |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Non-root runtime compatible with `-u "$(id -u):$(id -g)"` |
| `HOME` | `/tmp` | Writable home under `--read-only` root filesystem |
| `FLUTTER_ROOT` | `/opt/flutter` | Pre-cached read-only SDK with `/opt/flutter/bin/cache/lockfile -> /tmp/flutter.lockfile` |
| `PUB_CACHE` | `/pub-cache` | Mountable `:ro` offline pub cache (preserved by `mutation_test`) |
| `FLUTTER_SUPPRESS_ANALYTICS` | `true` | Disables telemetry by default |
| `HEALTHCHECK` | `dart --version` and `test -x /opt/flutter/bin/flutter` | Interval `30s`, timeout `10s`, retries `3` |

## 5. Quickstart (`base-flutter` Offline QA & `flutter-builder` APK/AAB)

### Headless Non-Root Air-Gapped QA (`sinfallas/base-flutter`)

```bash
# 1. Warm-up pub cache (online)
docker run --rm --restart=no \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd)/example-base:/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  flutter pub get

# 2. Air-gapped read-only QA execution (format, analyze, coverage, lcov, mutation_test)
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd)/example-base:/workspace" \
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

### Android APK / AAB Release Builder (`sinfallas/flutter-builder`)

```bash
docker compose --profile dev up --abort-on-container-exit
docker compose --profile dev down
```

## 6. Local Build, Validation (`example-base/`), and Trivy Audit

* **Headless QA image (`sinfallas/base-flutter`):** orchestrated via `docker-bake.hcl` (`validate-base`, `validate-base-arm64`, `release-base`) and `./build-base.sh` using the certified `example-base/` fixture:

```bash
# Preview resolved Bake plan and audit Dockerfile-base IaC
./build-base.sh --print
./build-base.sh --check

# Build locally, validate example-base/ + mutation_test + negative dart analyze + Trivy
./build-base.sh --local

# Verify linux/arm64 build and example-base/ execution
./build-base.sh --arm64-check

# Run pinned Trivy vulnerability scan directly
docker run --rm --restart=no \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb \
  image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 sinfallas/base-flutter:latest
```

* **Android release builder (`sinfallas/flutter-builder`):**

```bash
chmod +x build.sh
./build.sh
```

## 7. Source Code, Support, Author, and License

* **GitHub Repository:** [https://github.com/tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
* **Docker Hub (`base-flutter`):** [https://hub.docker.com/r/sinfallas/base-flutter](https://hub.docker.com/r/sinfallas/base-flutter)
* **Docker Hub (`flutter-builder`):** [https://hub.docker.com/r/sinfallas/flutter-builder](https://hub.docker.com/r/sinfallas/flutter-builder)
* **QA-11X Blueprints:** [https://github.com/tecno-consultores/qa-11x](https://github.com/tecno-consultores/qa-11x)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **License:** [GNU General Public License v2.0 only (GPL-2.0-only)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
