# sinfallas/flutter-builder

[![Docker Pulls flutter-builder](https://img.shields.io/docker/pulls/sinfallas/flutter-builder?style=flat&logo=docker&label=pulls&color=blue)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Arch flutter-builder](https://img.shields.io/badge/arch-linux%2Famd64-informational)](https://hub.docker.com/r/sinfallas/flutter-builder)
[![Android SDK 36](https://img.shields.io/badge/Android%20SDK-API%2036%20%7C%20Fastlane-blue)](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile)
[![License: MIT / Android SDK](https://img.shields.io/badge/License-MIT%20%2F%20Android%20SDK-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)

## Overview

`sinfallas/flutter-builder` is an all-in-one CI/CD release builder image on `ubuntu:26.04` designed for building obfuscated Android APKs and signed App Bundles (`.aab`), exporting debug symbols, and publishing directly to Google Play via Ruby Fastlane.

> Need lightweight, multi-arch, air-gapped QA testing? Use [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter).
> Need non-root interactive USB debugging on a physical Android phone? Use [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug).

## Supported Tags and Architectures

| Tag | Flutter Version | Base OS | Architecture |
| :--- | :--- | :--- | :--- |
| `latest` | `3.50.4` | `ubuntu:26.04` | `linux/amd64` |

## Preinstalled Toolchain

* **Java & Gradle:** OpenJDK `21` LTS (`JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64`), SHA-256 verified Gradle `9.9.4` (`GRADLE_HOME=/opt/gradle`), and pre-warmed Flutter Gradle Wrapper inside `GRADLE_USER_HOME=/root/.gradle`.
* **Android SDK (`ANDROID_SDK_ROOT=/usr/local/android-sdk`):**
  * SHA-256 verified Android Command-Line Tools `17093898` (all licenses pre-accepted)
  * `platform-tools` (`adb`), `platforms;android-36`, `build-tools;36.0.0`
  * `ndk;28.2.13676358`, `cmake;3.22.1`
* **Flutter:** Flutter `3.50.4` (`stable` channel) with `flutter precache --android` and Gradle plugin warmup completed during image build.
* **Release & Automation Tools:** Ruby + `fastlane`, `awscli`, `build-essential`, `aria2`, `pixz`, `ssh`, `git`.
* **Memory & Concurrency Guardrails:** Preconfigured `GRADLE_OPTS` and `/root/.gradle/gradle.properties` (`-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m`, `org.gradle.daemon=false`, `org.gradle.workers.max=2`, `org.gradle.caching=true`) to override Flutter template defaults (`-Xmx8G`) and avoid container swap thrashing.

## Environment Variables and Volumes

| Variable / Volume | Default | Description |
| :--- | :--- | :--- |
| `WORKDIR` | `/app` | Flutter application source mount (`./codigo_flutter:/app`) |
| `DEBUG_INFO_HOST_PATH` | `./debug_files` | Host output path mounted to `/debug-info` for `--split-debug-info` symbols |
| `GRADLE_OPTS` | `-Xmx2048m ... workers.max=2` | JVM heap and worker limits for Gradle |
| `APK_BUILD_CMD` | `flutter pub get && flutter build apk --release -v` | Release APK build command (`dev` / `pre` profiles) |
| `AAB_BUILD_CMD` | `flutter pub get && flutter build appbundle --release -v` | Release AAB build command (`pro` profile) |
| `FASTLANE_CMD` | `cd android && fastlane supply ...` | Google Play upload command (`pro` profile) |
| `PLAY_STORE_JSON_PATH` | `/tmp/secrets/google-play.json` | Host service account JSON mounted `:ro` to `/secrets/play_store_key.json` |
| `gradle-cache`, `pub-cache`, `android-sdk-cache` | Named volumes | Persistent build caches across ephemeral CI runs |

## Quickstart

### 1. Prepare `.env` from [`env.example`](https://github.com/tecno-consultores/flutter-builder/blob/main/env.example)

```bash
cp env.example .env
# Edit .env with your signing variables, PACKAGE_NAME, and PLAY_STORE_JSON_PATH
```

### 2. Build an APK (`dev` or `pre` profile)

```bash
docker compose --profile dev up --abort-on-container-exit
# Keep -v omitted to preserve gradle-cache, pub-cache, and android-sdk-cache
docker compose --profile dev down
```

### 3. Build an AAB and publish to Google Play (`pro` profile)

```bash
docker compose --profile pro up --abort-on-container-exit
docker compose --profile pro down
```

### 4. Standalone `docker run` example

```bash
docker run --rm --restart=no \
  -v "$(pwd):/app" \
  -v "$(pwd)/debug_files:/debug-info" \
  -v gradle-cache:/root/.gradle \
  -v pub-cache:/root/.pub-cache \
  -w /app \
  sinfallas/flutter-builder:latest \
  bash -c "flutter pub get && flutter build apk --release --obfuscate --split-debug-info=/debug-info -v"
```

## Image Family

| Image | Role | Architectures |
| :--- | :--- | :--- |
| [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter) | Headless air-gapped QA-11X test, coverage & mutation runner | `linux/amd64`, `linux/arm64` |
| [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug) | Non-root interactive Android USB debugging (`flutter run`, ADB, Hot Reload) | `linux/amd64` |
| [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder) | Android APK/AAB release builds and Fastlane Google Play publishing | `linux/amd64` |

## Source Code, Author, and License

* **GitHub Repository:** [tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
* **Dockerfile:** [`Dockerfile`](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **License:** [MIT License (`MIT`)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE) (Dockerfile/scripts; OCI image label `MIT AND LicenseRef-Android-SDK`)
* **Third-Party Image Software & Android SDK Notice:** Preinstalled OSS tools (`Flutter`/`Dart` `BSD-3-Clause`, `OpenJDK` `GPL-2.0-with-classpath-exception`, `Gradle`/`awscli` `Apache-2.0`, `Fastlane` `MIT`) retain their upstream licenses and copyright notices (`/usr/share/doc/*/copyright`). **Android SDK Notice:** Bundled Android SDK/NDK components are governed by the **Google Android Software Development Kit License Agreement** (including Section 3.4 redistribution restrictions); by using this image, you agree to comply with Google's SDK terms.
