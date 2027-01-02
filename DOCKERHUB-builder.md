# sinfallas/flutter-builder

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/flutter-builder?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Arch](https://img.shields.io/badge/Arch-linux%2Famd64-informational)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Android SDK 36](https://img.shields.io/badge/Android%20SDK-API%2036%20%7C%20Fastlane-blue)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![License: MIT / Android SDK](https://img.shields.io/badge/License-MIT%20%2F%20Android%20SDK-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

An all-in-one CI/CD release builder image on Ubuntu `26.04` LTS with **Flutter `3.50.4`**, **OpenJDK `21`**, **Gradle `9.9.4`**, **Android SDK `36` / NDK `28`**, and **Ruby Fastlane** — built to compile obfuscated Android APKs and signed App Bundles (`.aab`), export debug symbols, and publish to Google Play without installing mobile toolchains on your CI runner.

**Works 100% standalone** via `docker run`, Docker Compose, or any CI/CD provider. Part of the `sinfallas/flutter-*` image family alongside [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter) (headless multi-arch QA) and [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug) (non-root USB debugging).

---

## Quick Start (Standalone Usage)

### 1. Build a release APK with `docker run`

```bash
docker run --rm --restart=no \
  -v "$(pwd):/app" \
  -v "$(pwd)/debug_files:/debug-info" \
  -v flutter-gradle-cache:/root/.gradle \
  -v flutter-pub-cache:/root/.pub-cache \
  -w /app \
  sinfallas/flutter-builder:latest \
  bash -euo pipefail -c "flutter pub get && flutter build apk --release --obfuscate --split-debug-info=/debug-info"
```

### 2. Build an App Bundle (`.aab`)

```bash
docker run --rm --restart=no \
  -v "$(pwd):/app" \
  -v "$(pwd)/debug_files:/debug-info" \
  -v flutter-gradle-cache:/root/.gradle \
  -v flutter-pub-cache:/root/.pub-cache \
  -w /app \
  sinfallas/flutter-builder:latest \
  bash -euo pipefail -c "flutter pub get && flutter build appbundle --release --obfuscate --split-debug-info=/debug-info"
```

> Using the included `docker-compose.yml` profiles (`--profile dev`, `--profile pre`, `--profile pro` with Fastlane Google Play upload)? Grab `docker-compose.yml` and `env.example` from the [GitHub repository](https://github.com/tecno-consultores/flutter-builder).

---

## Supported Tags & Architectures

| Tag | Flutter / Base OS | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| `latest` | Flutter `3.50.4` (`ubuntu:26.04`) | `linux/amd64` | Full Android APK/AAB + Fastlane release builder |

---

## What's Included

- **Flutter & Gradle:** Flutter `3.50.4` (`stable`, pre-cached for Android), OpenJDK `21` LTS, Gradle `9.9.4` with pre-tuned `GRADLE_OPTS` (`-Xmx2048m`, `daemon=false`, `workers.max=2`) to avoid container OOM/swap thrashing.
- **Android SDK (`ANDROID_SDK_ROOT=/usr/local/android-sdk`):** Command-Line Tools `17093898` (licenses pre-accepted), `platform-tools` (`adb`), `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`, `cmake;3.22.1`.
- **Publishing & Automation:** Ruby + `fastlane`, `awscli`, `git`, `ssh`, `aria2`, `pixz`, `build-essential`.
- **Container Defaults:** `WORKDIR /app`, `CMD ["/bin/bash"]`; recommended persistent cache volumes for `/root/.gradle` and `/root/.pub-cache`.

---

## Documentation, Source & Support

- **Full Standalone Guide & Image Family Matrix:** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Source Code, `docker-compose.yml` & `env.example`:** [github.com/tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
- **Governance & Security Policies:** [GOVERNANCE.md](https://github.com/tecno-consultores/flutter-builder/blob/main/GOVERNANCE.md) · [CONTRIBUTING.md](https://github.com/tecno-consultores/flutter-builder/blob/main/CONTRIBUTING.md) · [SECURITY.md](https://github.com/tecno-consultores/flutter-builder/blob/main/SECURITY.md)
- **License:** [MIT](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE) (`MIT AND LicenseRef-Android-SDK`) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled OSS tools (`Flutter`/`Dart` BSD-3-Clause, `OpenJDK` GPL-2.0-CE, `Gradle`/`awscli` Apache-2.0, `Fastlane` MIT) retain their upstream licenses. **Android SDK Notice:** Bundled Android SDK/NDK components are subject to the Google Android SDK License Agreement (incl. Section 3.4 redistribution terms); using this image implies acceptance of Google's SDK terms.
