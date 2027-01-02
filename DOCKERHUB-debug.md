# sinfallas/flutter-debug

[![Docker Pulls](https://img.shields.io/docker/pulls/sinfallas/flutter-debug?style=flat&logo=docker&color=2ea44f)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![Arch](https://img.shields.io/badge/Arch-linux%2Famd64-informational)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![Non-Root](https://img.shields.io/badge/User-10001%3A10001%20non--root-brightgreen)](https://hub.docker.com/r/sinfallas/flutter-debug)
[![License: MIT / Android SDK](https://img.shields.io/badge/License-MIT%20%2F%20Android%20SDK-blue.svg)](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE)
[![Docs](https://img.shields.io/badge/Docs-EN%20%7C%20ES-0db7ed)](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/)

A ready-to-use, non-root (`10001:10001`) interactive **Flutter + Android SDK `36`** debugging image built on `sinfallas/base-flutter:3.50` (`debian:trixie-slim`). Run `flutter run` with **Hot Reload (`r`)**, **Hot Restart (`R`)**, and **Flutter DevTools** against a physical Android phone over USB — without installing Flutter, Java, or the Android SDK on your Linux host, and **without `--privileged`**.

**Works 100% standalone** on any Linux workstation with Docker. Part of the `sinfallas/flutter-*` image family alongside [`sinfallas/base-flutter`](https://hub.docker.com/r/sinfallas/base-flutter) (headless QA) and [`sinfallas/flutter-builder`](https://hub.docker.com/r/sinfallas/flutter-builder) (APK/AAB release builds).

> **Platform note:** Linux containers debug **Android** devices over USB; physical **iOS** devices require macOS and Xcode.

---

## Quick Start (Standalone Usage — Zero `--privileged`)

### Recommended Mode: Host ADB Server + `--network host`

Install only `adb` on your Linux host (`sudo apt install adb`), enable USB Debugging on your phone, and connect the container as an ADB client to `127.0.0.1:5037` (survives cable replugs and exposes DevTools directly on localhost):

```bash
# 1. Authorize your Android phone on the host
adb start-server && adb devices

# 2. Launch interactive Flutter debugging with Hot Reload
docker run --rm -it --restart=no \
  --network host \
  --cap-drop=ALL --security-opt=no-new-privileges:true \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -e GRADLE_USER_HOME=/gradle-cache \
  -e ANDROID_USER_HOME=/tmp/.android \
  -v "$(pwd):/workspace" \
  -v "${HOME}/.cache/pub-cache:/pub-cache" \
  -v "${HOME}/.gradle:/gradle-cache" \
  -v "${HOME}/.android:/tmp/.android" \
  -w /workspace \
  sinfallas/flutter-debug:latest \
  flutter run
```

> Want **direct USB passthrough** with zero host `adb` installed (using `--device-cgroup-rule='c 189:* rmw'` + `plugdev` group)? See the full step-by-step instructions in the [GitHub README (`README-debug.md`)](https://github.com/tecno-consultores/flutter-builder/blob/main/README-debug.md) or the [Docker Images Guide](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/).

---

## Supported Tags & Architectures

| Tag | Flutter / Android SDK | Architecture | Notes |
| :--- | :--- | :--- | :--- |
| `latest`, `stable`, `3.50` | Flutter `3.50.4` + OpenJDK `21` + Android SDK `36` | `linux/amd64` | Google Android SDK Linux tools target `amd64` |

---

## What's Included

- **Flutter & Dart:** Flutter `3.50.4` (`sinfallas/base-flutter:3.50`) pre-cached with `--android` engine artifacts, `lcov`, `libsqlite3-dev`, `mutation_test`.
- **Android SDK & Java:** OpenJDK `21` headless, `platform-tools` (`adb`), `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`, `cmake;3.22.1` (licenses pre-accepted).
- **USB & Memory Guardrails:** `usbutils` (`lsusb`) and pre-tuned `GRADLE_OPTS` (`-Xmx2048m`, `daemon=false`, `workers.max=2`) to prevent container swap thrashing.
- **Container Defaults:** `USER 10001:10001` (`appuser`), `WORKDIR /workspace`, `HOME=/tmp`, `ANDROID_SDK_ROOT=/opt/android-sdk`, `PUB_CACHE=/pub-cache`, `GRADLE_USER_HOME=/gradle-cache`.

---

## Documentation, Source & Support

- **Full Standalone Guide (Host ADB & Direct USB Passthrough):** [English](https://docs-11x.tecnoconsultores.net/qa-11x/docker-images/) · [Español](https://docs-11x.tecnoconsultores.net/es/qa-11x/docker-images/)
- **Docker Troubleshooting:** [docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/](https://docs-11x.tecnoconsultores.net/qa-11x/docker-troubleshooting/)
- **Source Code & `Dockerfile-debug`:** [github.com/tecno-consultores/flutter-builder](https://github.com/tecno-consultores/flutter-builder)
- **Governance & Security Policies:** [GOVERNANCE.md](https://github.com/tecno-consultores/flutter-builder/blob/main/GOVERNANCE.md) · [CONTRIBUTING.md](https://github.com/tecno-consultores/flutter-builder/blob/main/CONTRIBUTING.md) · [SECURITY.md](https://github.com/tecno-consultores/flutter-builder/blob/main/SECURITY.md)
- **License:** [MIT](https://github.com/tecno-consultores/flutter-builder/blob/main/LICENSE) (`MIT AND LicenseRef-Android-SDK`) — Copyright (C) 2026 Jesus Palencia (Tecno Consultores). Bundled OSS tools (`Flutter`/`Dart` BSD-3-Clause, `OpenJDK` GPL-2.0-CE) retain their upstream licenses. **Android SDK Notice:** Bundled Android SDK/NDK components are subject to the Google Android SDK License Agreement (incl. Section 3.4 redistribution terms); using this image implies acceptance of Google's SDK terms.
