# flutter-builder, sinfallas/flutter-debug & sinfallas/base-flutter

[![Docker Pulls flutter-builder](https://img.shields.io/docker/pulls/sinfallas/flutter-builder?style=flat&logo=docker&label=flutter-builder%20pulls&color=blue)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Docker Pulls flutter-debug](https://img.shields.io/docker/pulls/sinfallas/flutter-debug?style=flat&logo=docker&label=flutter-debug%20pulls&color=2ea44f)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![Docker Pulls base-flutter](https://img.shields.io/docker/pulls/sinfallas/base-flutter?style=flat&logo=docker&label=base-flutter%20pulls&color=0db7ed)](https://hub.docker.com/r/sinfallas/base-flutter)
[![Multi-Arch base-flutter](https://img.shields.io/badge/base--flutter-linux%2Famd64%20%7C%20linux%2Farm64-informational)](https://hub.docker.com/r/sinfallas/base-flutter)
[![License: MIT / Android SDK](https://img.shields.io/badge/License-MIT%20%2F%20Android%20SDK-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
[![QA-11X Rule Zero](https://img.shields.io/badge/QA--11X-Non--Root%20%7C%20Offline--Ready-0db7ed)](https://github.com/tecno-consultores/qa-11x)

## 1. Purpose and Image Ecosystem

This repository maintains three complementary Flutter Docker images covering the full development, QA, debugging, and release lifecycle:

1. **`sinfallas/base-flutter`** ([`Dockerfile-base`](Dockerfile-base) · [Docker Hub README](README-base.md)): Lightweight, headless, non-root (`10001:10001`), multi-architecture (`linux/amd64`, `linux/arm64`) **QA-11X Rule Zero** runner engineered for offline `--network none --read-only` unit/widget testing, LCOV coverage, SQLite3 FFI, and mutation testing.
2. **`sinfallas/flutter-debug`** ([`Dockerfile-debug`](Dockerfile-debug) · [Docker Hub README](README-debug.md)): Non-root (`10001:10001`) interactive **Android USB debugging** image derived from `sinfallas/base-flutter:3.50`, adding OpenJDK 21, Android SDK 36, NDK 28, CMake, ADB (`platform-tools`), `usbutils`, and `flutter precache --android` for `flutter run`, Hot Reload, and DevTools on physical Android devices via USB cable.
3. **`sinfallas/flutter-builder`** ([`Dockerfile`](Dockerfile) · [Docker Hub README](README-builder.md)): Full Android **APK/AAB release builder** with OpenJDK 21, Android SDK 36, NDK 28, Gradle 9, Flutter, AWS CLI, and Ruby Fastlane for obfuscated builds and Google Play publishing (`linux/amd64`).

## 2. Supported Tags, Architectures, and Comparison Matrix

| Image | Dockerfile | Docker Hub README | Tags | Base OS & Flutter | Runtime User | Architectures | Primary Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `sinfallas/base-flutter` | [`Dockerfile-base`](Dockerfile-base) | [`README-base.md`](README-base.md) | `latest`, `stable`, `3.50` | Debian `trixie-slim` + Flutter `3.50.4` | `10001:10001` (non-root) | `linux/amd64`, `linux/arm64` | Headless air-gapped QA-11X test/coverage/mutation runner |
| `sinfallas/flutter-debug` | [`Dockerfile-debug`](Dockerfile-debug) | [`README-debug.md`](README-debug.md) | `latest`, `stable`, `3.50` | `sinfallas/base-flutter:3.50` + OpenJDK `21` + Android SDK `36` + ADB | `10001:10001` (non-root) | `linux/amd64` | Interactive USB debug (`flutter run`, Hot Reload, DevTools) on physical Android devices |
| `sinfallas/flutter-builder` | [`Dockerfile`](Dockerfile) | [`README-builder.md`](README-builder.md) | `latest` | Ubuntu `26.04` + Flutter `3.50.4` + Android SDK `36` + Fastlane | `root` (CI/CD) | `linux/amd64` | Android APK/AAB release builds, obfuscation & Google Play publishing |

> **iOS note:** Linux containers only support compiling and USB debugging for **Android**. Physical iOS debugging requires macOS + Xcode.

## 3. Preinstalled Toolchains

### `sinfallas/base-flutter` (`Dockerfile-base`, Non-Root QA-11X)
* **SDK & Test Engine:** Flutter `3.50.4` (SHA-256 verified tarball on `amd64`, commit-SHA pinned `fd84ba6db81a704a5cc59ea539c3ecc244c930b3` on `arm64`), `flutter_tester` and `sky_engine` pre-cached (`--universal --linux`).
* **QA & FFI Libraries:** `dart format`, `dart analyze`, `flutter test --no-pub --coverage`, `lcov`, `libsqlite3-0`, `libsqlite3-dev`, and pre-activated `mutation_test` `1.8.1` (`/usr/local/bin/mutation_test`, preserving caller `PUB_CACHE=/pub-cache`).
* **SBOM (`pubspec.lock`):** Generated directly with Aqua Trivy (`trivy fs --format cyclonedx --output bom.json .`).

### `sinfallas/flutter-debug` (`Dockerfile-debug`, Non-Root Android USB Debug)
* **Inherited QA Base:** Everything in `sinfallas/base-flutter:3.50` (Flutter `3.50.4`, Dart, `lcov`, `sqlite3`, `mutation_test`).
* **Android Debug Toolchain:** OpenJDK `21` headless (`JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64`), SHA-256 verified Android Command-Line Tools `17093898`, `platform-tools` (`adb`), `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`, `cmake;3.22.1`, `usbutils` (`lsusb`), pre-accepted SDK licenses, and `flutter precache --android`.
* **Runtime Guardrails:** Pre-sized `GRADLE_OPTS` (`-Xmx2048m`, `daemon=false`, `workers.max=2`) and writable `1777` cache mount points (`/gradle-cache`, `/pub-cache`, `/tmp/.android`) compatible with both `10001:10001` and `-u "$(id -u):$(id -g)"`.

### `sinfallas/flutter-builder` (`Dockerfile`, Android Release Builder)
* **OS & SDKs:** Ubuntu `26.04`, OpenJDK `21`, SHA-256 verified Gradle `9.9.4`, Android Command-Line Tools `17093898` + SDK API `36` (`build-tools;36.0.0`), NDK `28.2.13676358`, CMake `3.22.1`, SHA-256 verified Flutter `3.50.4` (+ dynamic Gradle wrapper warmup), Ruby + Fastlane, `awscli`, `aria2`, `pixz`.

## 4. Environment Variables, Permissions, and HEALTHCHECK (`base-flutter` & `flutter-debug`)

| Setting | `base-flutter` | `flutter-debug` | Description |
| :--- | :--- | :--- | :--- |
| `USER` | `10001:10001` | `10001:10001` | Non-root runtime compatible with `-u "$(id -u):$(id -g)"` |
| `HOME` | `/tmp` | `/tmp` | Writable home under `--read-only` root filesystem |
| `FLUTTER_ROOT` | `/opt/flutter` | `/opt/flutter` | Pre-cached read-only SDK with `/opt/flutter/bin/cache/lockfile -> /tmp/flutter.lockfile` |
| `PUB_CACHE` | `/pub-cache` | `/pub-cache` | Mountable offline/shared Pub cache |
| `JAVA_HOME` | — | `/usr/lib/jvm/java-21-openjdk-amd64` | OpenJDK 21 JDK path for Gradle |
| `ANDROID_SDK_ROOT` / `ANDROID_HOME` | — | `/opt/android-sdk` | Preinstalled read-only Android SDK |
| `ANDROID_USER_HOME` | — | `/tmp/.android` | Writable mount point to persist `adbkey` / `adbkey.pub` (`$HOME/.android`) |
| `GRADLE_USER_HOME` | — | `/gradle-cache` | Writable mount point for persistent Gradle caches |
| `FLUTTER_SUPPRESS_ANALYTICS` | `true` | `true` | Disables telemetry by default |
| `HEALTHCHECK` | `dart` + `flutter` | `dart` + `adb` + `java` + `flutter` | Interval `30s`, timeout `10s`, retries `3` |

## 5. Quickstart

### A. Headless Non-Root Air-Gapped QA (`sinfallas/base-flutter`)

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

### B. Interactive Android USB Debugging (`sinfallas/flutter-debug`)

**Prerequisites:** Enable **USB Debugging** on your Android phone, connect via a data USB cable, and ensure Linux `udev` rules (`android-sdk-platform-tools-common` or `/etc/udev/rules.d/51-android.rules` with group `plugdev`) are configured on the host.

1. **Mode 1 — Host ADB Server (`debug-usb`, recommended):** zero USB passthrough, survives cable unplug/replug, reuses host `~/.android/adbkey`, and exposes Flutter DevTools on `127.0.0.1`.

```bash
# On host: start ADB server and accept the RSA prompt on the phone
adb start-server && adb devices

# Run interactive flutter run (Hot Reload: r, Hot Restart: R, Quit: q)
HOST_UID="$(id -u)" HOST_GID="$(id -g)" FLUTTER_APP_DIR="./codigo_flutter" \
  docker compose --profile debug-usb run --rm debug-usb
```

2. **Mode 2 — Direct USB Passthrough (`debug-usb-direct`, no host `adb`, no `--privileged`):** uses `device_cgroup_rules: ["c 189:* rmw"]` + `/dev/bus/usb` + `plugdev` group.

```bash
# On host: stop any running ADB daemon to avoid USB claim conflicts
adb kill-server 2>/dev/null || true

HOST_UID="$(id -u)" HOST_GID="$(id -g)" PLUGDEV_GID="$(getent group plugdev | cut -d: -f3)" \
  FLUTTER_APP_DIR="./codigo_flutter" \
  docker compose --profile debug-usb-direct run --rm debug-usb-direct
```

*(See [`README-debug.md`](README-debug.md) for standalone `docker run` commands, `FLUTTER_RUN_ARGS`, and troubleshooting.)*

### C. Android APK / AAB Release Builder (`sinfallas/flutter-builder`)

```bash
cp env.example .env
# Edit .env with your signing credentials, PACKAGE_NAME, and PLAY_STORE_JSON_PATH

# Build release APK (dev / pre)
docker compose --profile dev up --abort-on-container-exit
docker compose --profile dev down

# Build release AAB and publish with Fastlane (pro)
docker compose --profile pro up --abort-on-container-exit
docker compose --profile pro down
```

## 6. Local Build, Validation, and Trivy Audit

* **Headless QA image (`sinfallas/base-flutter`):** orchestrated via [`docker-bake.hcl`](docker-bake.hcl) (`validate-base`, `validate-base-arm64`, `release-base`) and [`build-base.sh`](build-base.sh):

```bash
./build-base.sh --print
./build-base.sh --check
./build-base.sh --local
./build-base.sh --arm64-check
```

* **Android USB debug image (`sinfallas/flutter-debug`):** orchestrated via [`docker-bake.hcl`](docker-bake.hcl) (`validate-debug`, `release-debug`) and [`build-debug.sh`](build-debug.sh):

```bash
# Preview Bake plan and audit Dockerfile-debug + docker-compose.yml
./build-debug.sh --print
./build-debug.sh --check

# Build locally, validate JDK/SDK/ADB/flutter doctor + Trivy, and tag :3.50, :stable, :latest
./build-debug.sh --local
```

* **Full Flutter image family orchestrator (`base-flutter` → `flutter-debug` → `flutter-builder`):**

```bash
chmod +x build.sh
./build.sh --check
./build.sh
```

* **Direct Trivy vulnerability scan (example):**

```bash
docker run --rm --restart=no \
  -v /var/run/docker.sock:/var/run/docker.sock:ro \
  -v qa11x_trivy_cache:/root/.cache/trivy \
  aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb \
  image --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 sinfallas/flutter-debug:latest
```

## 7. Docker Hub READMEs, Source Code, Author, and License

* **Docker Hub READMEs:**
  * [`README-base.md`](README-base.md) → [hub.docker.com/r/sinfallas/base-flutter](https://hub.docker.com/r/sinfallas/base-flutter)
  * [`README-debug.md`](README-debug.md) → [hub.docker.com/r/sinfallas/flutter-debug](https://hub.docker.com/r/sinfallas/flutter-debug)
  * [`README-builder.md`](README-builder.md) → [hub.docker.com/r/sinfallas/flutter-builder](https://hub.docker.com/r/sinfallas/flutter-builder)
* **GitHub Repository:** [https://github.com/tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
* **QA-11X Blueprints:** [https://github.com/tecno-consultores/qa-11x](https://github.com/tecno-consultores/qa-11x)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **Governance & Security:** [GOVERNANCE.md](GOVERNANCE.md) · [CONTRIBUTING.md](CONTRIBUTING.md) · [SECURITY.md](SECURITY.md)
* **License:** Repository definitions, Dockerfiles, scripts, documentation, and `example-base/` fixtures are distributed under the [MIT License (`MIT`)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE). OCI labels: `MIT` (`sinfallas/base-flutter`) and `MIT AND LicenseRef-Android-SDK` (`sinfallas/flutter-debug`, `sinfallas/flutter-builder`).
* **Third-Party Image Software & Android SDK Notice:** Preinstalled open-source tools (`Flutter SDK`/`Dart SDK`/`mutation_test` `BSD-3-Clause`, `lcov` `GPL-2.0-or-later`, `OpenJDK` `GPL-2.0-with-classpath-exception`, `Gradle`/`awscli` `Apache-2.0`, `Fastlane` `MIT`) remain governed by their respective upstream licenses. **Android SDK Notice (`flutter-debug` & `flutter-builder` only):** Those two images bundle Android SDK/NDK components governed by the **Google Android Software Development Kit License Agreement** (including Section 3.4 redistribution restrictions); by using them, you agree to comply with Google's SDK terms. `sinfallas/base-flutter` contains **no** Android SDK components. Executing these containers to compile or test your Flutter app imposes no copyleft on your application code or binaries.
