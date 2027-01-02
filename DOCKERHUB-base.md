# sinfallas/base-flutter

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/base-flutter?style=flat&logo=docker&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Multi-Arch](https://img.shields.io/badge/Arch-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/base-flutter)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A ready-to-use, headless, non-root, multi-architecture **Flutter & Dart** container image (`debian:trixie-slim`) preloaded with **Flutter SDK `3.50.4`**, **`dart format`**, **`dart analyze`**, **`flutter test`**, **`lcov`**, **SQLite3 FFI libraries**, and **`mutation_test`** — so you can format, analyze, and test Dart/Flutter apps without installing Flutter on your host.

**Works 100% standalone** in any local project or CI/CD pipeline. It is also used as an official Flutter test image by the [QA-11X](https://docs-11x.tecnoconsultores.net/qa-11x/) ecosystem, though **no QA-11X setup is required**.

> Need interactive USB debugging on a physical Android phone? Use [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug).
> Need Android APK/AAB release builds and Fastlane publishing? Use [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder).

---

## Quick Start (Standalone Usage)

### 1. Fetch Pub dependencies and run format, analyze & unit tests

```bash
docker run --rm \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/pub-cache:/pub-cache" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  bash -euo pipefail -c "flutter pub get && dart format --output=none --set-exit-if-changed . && dart analyze && flutter test --coverage"
```

### 2. Optional: Air-gapped offline test & coverage run (`--network none --read-only`)

Once `${HOME}/.cache/pub-cache` is populated (`flutter pub get`), run completely offline:

```bash
docker run --rm --restart=no --network none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/pub-cache:/pub-cache:ro" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  bash -euo pipefail -c "dart analyze --fatal-infos --fatal-warnings && flutter test --no-pub --coverage && lcov --summary coverage/lcov.info"
```

---

## Supported Tags & Architectures

| Tag | Flutter Version / Base OS | Architectures | Channel |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `3.50` | Flutter `3.50.4` (`debian:trixie-slim`) | `linux/amd64`, `linux/arm64` | Current stable default |

---

## What's Included

- **Flutter & Dart SDK:** Flutter `3.50.4` pre-cached with `--universal --linux` (`flutter_tester`, `sky_engine`), read-only filesystem compatible.
- **Analysis, Coverage & Mutation:** `dart format`, `dart analyze`, `flutter test`, `lcov`, pre-activated `mutation_test` `1.8.1`.
- **Native FFI Libraries:** `libsqlite3-0`, `libsqlite3-dev`, `libglu1-mesa`.
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /workspace`, `HOME=/tmp`, `FLUTTER_ROOT=/opt/flutter`, `PUB_CACHE=/pub-cache`, telemetry disabled (`FLUTTER_SUPPRESS_ANALYTICS=true`).

---

## Documentation, Source & Support

- **Full Standalone Guide, CI/CD & Image Family Matrix:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting (UID/GID, caches & read-only tips):** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code & `Dockerfile-base`:** [github.com/tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
- **Governance & Security Policies:** [GOVERNANCE.md](https://github.com/tecno-consultores/flutter-builder/blob/main/GOVERNANCE.md) · [CONTRIBUTING.md](https://github.com/tecno-consultores/flutter-builder/blob/main/CONTRIBUTING.md) · [SECURITY.md](https://github.com/tecno-consultores/flutter-builder/blob/main/SECURITY.md)
- **License:** [MIT](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled tools (`Flutter`/`Dart`/`mutation_test` BSD-3-Clause, `lcov` GPL-2.0+) retain their upstream licenses (no Android SDK included); executing this container imposes no copyleft on your source code or outputs.
