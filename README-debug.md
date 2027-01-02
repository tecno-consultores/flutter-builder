# sinfallas/flutter-debug

[![Docker Pulls flutter-debug](https://img.shields.io/docker/pulls/sinfallas/flutter-debug?style=flat&logo=docker&label=pulls&color=2ea44f)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![Arch flutter-debug](https://img.shields.io/badge/arch-linux%2Famd64-informational)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![Non-Root 10001](https://img.shields.io/badge/user-10001%3A10001%20non--root-brightgreen)](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-debug)
[![Android SDK 36](https://img.shields.io/badge/Android%20SDK-API%2036%20%7C%20ADB%20%7C%20NDK%2028-3ddc84)](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-debug)
[![License: MIT / Android SDK](https://img.shields.io/badge/License-MIT%20%2F%20Android%20SDK-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)

## Overview

`sinfallas/flutter-debug` is a non-root (`10001:10001`) interactive Android USB debugging image derived directly from `sinfallas/base-flutter:3.50` (`debian:trixie-slim`).

It adds OpenJDK 21, the Android SDK (`platform-tools`/`adb`, `build-tools`, `platforms;android-36`, `ndk`, `cmake`), `usbutils`, and pre-cached Android Flutter engine artifacts (`flutter precache --android`) so you can run `flutter run` with Hot Reload (`r`), Hot Restart (`R`), and Flutter DevTools against a **physical Android phone connected over USB** without installing Flutter, Java, or the Android SDK on your host OS.

> **Platform note:** Linux containers support debugging **Android** devices over USB. Physical **iOS** devices require macOS and Xcode.

## Supported Tags and Architectures

| Tag | Flutter Version | Base Image | Architecture |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `3.50` | `3.50.4` | `sinfallas/base-flutter:3.50` (`debian:trixie-slim`) | `linux/amd64` |

*(Android SDK `platform-tools`, `build-tools`, `ndk`, and `cmake` binaries from Google are distributed for `linux/amd64`.)*

## Preinstalled Toolchain

* **Inherited from `sinfallas/base-flutter:3.50`:** Flutter `3.50.4`, Dart SDK, `flutter_tester`, `lcov`, `libsqlite3-dev`, `mutation_test`.
* **JDK:** OpenJDK `21` headless (`openjdk-21-jdk-headless`, `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64`).
* **Android SDK (SHA-256 verified Command-Line Tools `17093898`):**
  * `platform-tools` (`adb`)
  * `platforms;android-36`
  * `build-tools;36.0.0`
  * `ndk;28.2.13676358`
  * `cmake;3.22.1`
  * All Android SDK licenses pre-accepted.
* **Flutter Android Engine:** Pre-cached with `flutter precache --android` so non-root runtime runs do not fail trying to write into read-only `/opt/flutter/bin/cache`.
* **USB Diagnostics & Gradle Guardrails:** `usbutils` (`lsusb`) and JVM memory/worker caps via `GRADLE_OPTS` to prevent swap thrashing inside containers.

## Environment Variables, Permissions, and HEALTHCHECK

| Setting | Default Value | Purpose |
| :--- | :--- | :--- |
| `USER` | `10001:10001` (`appuser`) | Non-root runtime compatible with `-u "$(id -u):$(id -g)"` |
| `WORKDIR` | `/workspace` | Mount point for your Flutter app source |
| `HOME` | `/tmp` | Ephemeral writable home directory |
| `JAVA_HOME` | `/usr/lib/jvm/java-21-openjdk-amd64` | OpenJDK 21 location for Gradle |
| `ANDROID_SDK_ROOT` / `ANDROID_HOME` | `/opt/android-sdk` | Read-only preinstalled Android SDK |
| `ANDROID_USER_HOME` | `/tmp/.android` | Mountable writable dir for `adbkey` / `adbkey.pub` (matches `$HOME/.android`, mode `1777`) |
| `GRADLE_USER_HOME` | `/gradle-cache` | Mountable persistent Gradle cache (mode `1777`) |
| `PUB_CACHE` | `/pub-cache` | Mountable persistent Pub cache (mode `1777`) |
| `GRADLE_OPTS` | `-Xmx2048m ... daemon=false workers.max=2` | Prevents Gradle OOM / swap thrashing |
| `HEALTHCHECK` | `dart`, `adb`, `java`, and `flutter` executable | Interval `30s`, timeout `10s`, retries `3` |

## Prerequisites (Host Linux & Android Device)

1. **On your Android phone:**
   * Enable **Developer Options** → **USB Debugging**.
   * On Xiaomi/MIUI/HyperOS devices, also enable **Install via USB** and **USB Debugging (Security settings)**.
   * Connect with a **data-capable** USB cable and accept the RSA prompt (*"Allow USB debugging?"*).
2. **On your Linux host (udev rules):**
   * Install `android-sdk-platform-tools-common` (Debian/Ubuntu) or configure `/etc/udev/rules.d/51-android.rules` (`MODE="0660", GROUP="plugdev"`), reload rules (`sudo udevadm control --reload-rules && sudo udevadm trigger`), and ensure your user is in the `plugdev` group.

## Usage Modes (Zero `--privileged` Required)

Never run two ADB servers fighting over the same USB device. Choose **one** of the two modes below:

### Mode A (Recommended): Host ADB Server + `--network host`

Install only `adb` on the Linux host (`sudo apt install adb`). The container connects as an ADB client to `127.0.0.1:5037`. This requires **no USB passthrough**, survives cable unplug/replug without restarting the container, reuses your host `~/.android/adbkey`, and exposes Flutter DevTools directly on `127.0.0.1`.

```bash
# 1. Start ADB on the host and authorize your phone
adb start-server && adb devices

# 2. Run interactive Flutter debug session with Hot Reload (r / R / q)
docker run --rm -it --restart=no \
  --network host \
  --security-opt=no-new-privileges:true \
  --cap-drop=ALL \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -e GRADLE_USER_HOME=/gradle-cache \
  -e ANDROID_USER_HOME=/tmp/.android \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache" \
  -v "${HOME}/.gradle:/gradle-cache" \
  -v "${HOME}/.android:/tmp/.android" \
  -w /workspace \
  sinfallas/flutter-debug:latest \
  flutter run
```

**With Docker Compose (`debug-usb` profile):**

```bash
adb start-server && adb devices
HOST_UID="$(id -u)" HOST_GID="$(id -g)" FLUTTER_APP_DIR="$(pwd)" \
  docker compose --profile debug-usb run --rm debug-usb
```

### Mode B: Direct USB Passthrough (No Host `adb`, Without `--privileged`)

If you do not want `adb` installed on the host, stop any host ADB daemon first (`adb kill-server`) and grant non-privileged USB character device access (`c 189:* rmw` + `plugdev` group). Persist `/tmp/.android` so you only authorize the RSA fingerprint once.

```bash
# 1. Make sure no host ADB daemon holds the USB interface
adb kill-server 2>/dev/null || true

# 2. Run interactive Flutter debug session with direct USB access
docker run --rm -it --restart=no \
  --network host \
  --security-opt=no-new-privileges:true \
  --cap-drop=ALL \
  --device-cgroup-rule='c 189:* rmw' \
  --group-add "$(getent group plugdev | cut -d: -f3)" \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -e GRADLE_USER_HOME=/gradle-cache \
  -e ANDROID_USER_HOME=/tmp/.android \
  -v /dev/bus/usb:/dev/bus/usb \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache" \
  -v "${HOME}/.gradle:/gradle-cache" \
  -v "${HOME}/.android:/tmp/.android" \
  -w /workspace \
  sinfallas/flutter-debug:latest \
  bash -euo pipefail -c "adb start-server && adb devices && exec flutter run"
```

**With Docker Compose (`debug-usb-direct` profile):**

```bash
adb kill-server 2>/dev/null || true
HOST_UID="$(id -u)" HOST_GID="$(id -g)" PLUGDEV_GID="$(getent group plugdev | cut -d: -f3)" \
  FLUTTER_APP_DIR="$(pwd)" \
  docker compose --profile debug-usb-direct run --rm debug-usb-direct
```

## Quick Diagnostics

* Open an interactive shell in the container: `docker compose --profile debug-usb run --rm debug-usb bash`
* Check device authorization: `adb devices` (expected: `<serial>  device`; if `unauthorized`, unlock the phone and accept the RSA prompt; if `no permissions`, check `udev` rules and `PLUGDEV_GID`).
* Check toolchain health: `flutter doctor -v` and `flutter devices`.
* Check raw USB visibility (Mode B): `lsusb`.

## Image Family

| Image | Role | Architectures |
| :--- | :--- | :--- |
| [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter) | Headless air-gapped QA-11X test, coverage & mutation runner | `linux/amd64`, `linux/arm64` |
| [`sinfallas/flutter-debug`](https://hub.docker.com/r/sinfallas/flutter-debug) | Non-root interactive Android USB debugging (`flutter run`, ADB, Hot Reload) | `linux/amd64` |
| [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder) | Android APK/AAB release builds and Fastlane Google Play publishing | `linux/amd64` |

## Source Code, Author, and License

* **GitHub Repository:** [tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
* **Dockerfile:** [`Dockerfile-debug`](https://github.com/tecno-consultores/flutter-builder/blob/main/Dockerfile-debug)
* **Author:** Copyright (C) 2026 Jesus Palencia `<sinfallas@gmail.com>` (Creado en Tecno Consultores)
* **License:** [MIT License (`MIT`)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE) (Dockerfile/scripts; OCI image label `MIT AND LicenseRef-Android-SDK`)
* **Third-Party Image Software & Android SDK Notice:** Preinstalled OSS tools (`Flutter`/`Dart` `BSD-3-Clause`, `OpenJDK` `GPL-2.0-with-classpath-exception`) retain their upstream licenses. **Android SDK Notice:** Bundled Android SDK/NDK components are governed by the **Google Android Software Development Kit License Agreement** (including Section 3.4 redistribution restrictions); by using this image, you agree to comply with Google's SDK terms.
