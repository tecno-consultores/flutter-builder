# flutter-builder

 [![Descargas de Docker](https://img.shields.io/docker/pulls/sinfallas/flutter-builder?style=flat&logo=docker&color=blue)](https://hub.docker.com/r/sinfallas/flutter-builder)

Environment designed to be used in CI/CD flows to compile modern Android APKs or App Bundles, and automate releases to Google Play Store using Fastlane.

## 🛠️ Stack & Versions

* **OS:** Ubuntu 26.04
* **Java:** OpenJDK 21 (LTS)
* **Gradle:** 9.7.1 (System) & 9.3.1 (Pre-cached Flutter Wrapper)
* **Android SDK:** API 36 (Build Tools 36.0.0)
* **Android NDK:** 28.2.13676358 & CMake 3.22.1
* **Flutter:** 3.47.9 (Stable Channel)
* **Publishing:** Ruby + Fastlane (Included)

## 🚀 Usage (Docker Compose)

This image is built to act as an ephemeral CI/CD runner. It supports Docker Compose profiles to separate standard APK builds from Production App Bundle generation and Google Play publishing.

### 1. Project Structure
Place your Flutter project inside a folder (e.g., `codigo_flutter`) in the same directory as your `docker-compose.yml` and `.env` file:
```text
.
├── docker-compose.yml
├── .env
└── codigo_flutter/
    ├── pubspec.yaml
    ├── lib/
    ├── android/
    │   └── fastlane/  <-- (Required for Play Store deployment)
    └── ...
```

### 2. Environment Variables (.env)
Create a `.env` file to manage the container setup and inject secure credentials for the production build:
```env
hostname=flutter_ci_runner
pull_policy=always
GRADLE_OPTS=-Xmx2048m -Dorg.gradle.jvmargs=-Xmx2048m -Dorg.gradle.daemon=false -Dorg.gradle.workers.max=2 -Dorg.gradle.caching=true

# Required for 'pro' profile (Google Play Publishing)
PLAY_STORE_JSON_PATH="/path/to/your/secrets/google-play.json"
PACKAGE_NAME="com.tu.empresa.app"
KEYSTORE_PASSWORD="your_keystore_password"
KEY_ALIAS="your_key_alias"
KEY_PASSWORD="your_key_password"
```

### 3. docker-compose.yml
Use the following configuration leveraging profiles (`dev`, `pre`, `pro`):

```yaml
services:
  build-apk:
    image: sinfallas/flutter-builder:latest
    profiles: ["dev", "pre"]
    container_name: ${hostname:-flutter_ci_runner}
    hostname: ${hostname:-flutter_ci_runner}
    pull_policy: ${pull_policy:-always}
    volumes:
      - ./codigo_flutter:/app
      - gradle-cache:/root/.gradle
      - pub-cache:/root/.pub-cache
      - android-sdk-cache:/usr/local/android-sdk
    working_dir: /app
    environment:
      - GRADLE_OPTS=${GRADLE_OPTS:--Xmx2048m -Dorg.gradle.jvmargs=-Xmx2048m -Dorg.gradle.daemon=false -Dorg.gradle.workers.max=2 -Dorg.gradle.caching=true}
    command: bash -c "flutter pub get && flutter build apk --release -v"

  build-publish-aab:
    image: sinfallas/flutter-builder:latest
    profiles: ["pro"]
    container_name: ${hostname:-flutter_ci_runner}
    hostname: ${hostname:-flutter_ci_runner}
    pull_policy: ${pull_policy:-always}
    volumes:
      - ./codigo_flutter:/app
      - gradle-cache:/root/.gradle
      - pub-cache:/root/.pub-cache
      - android-sdk-cache:/usr/local/android-sdk
      - ${PLAY_STORE_JSON_PATH:-/tmp/secrets/google-play.json}:/secrets/play_store_key.json:ro
    working_dir: /app
    environment:
      - GRADLE_OPTS=${GRADLE_OPTS:--Xmx2048m -Dorg.gradle.jvmargs=-Xmx2048m -Dorg.gradle.daemon=false -Dorg.gradle.workers.max=2 -Dorg.gradle.caching=true}
      - KEYSTORE_PASSWORD=${KEYSTORE_PASSWORD:-}
      - KEY_ALIAS=${KEY_ALIAS:-}
      - KEY_PASSWORD=${KEY_PASSWORD:-}
      - PACKAGE_NAME=${PACKAGE_NAME:-}
    command: >
      bash -c "flutter pub get && 
      flutter build appbundle --release -v && 
      cd android && 
      fastlane supply --track production --aab ../build/app/outputs/bundle/release/app-release.aab --json_key /secrets/play_store_key.json --package_name $$PACKAGE_NAME"

volumes:
  gradle-cache:
  pub-cache:
  android-sdk-cache:
```

### 4. Trigger the Build

**For Development / Pre-release (Builds APK):**
```bash
docker compose --profile dev up --abort-on-container-exit
docker compose --profile dev down
```
*Artifact location:* `./codigo_flutter/build/app/outputs/flutter-apk/app-release.apk`

**For Production (Builds AAB & Publishes to Play Store):**
*Ensure your `.env` variables are correctly set or exported in your CI runner before executing.*
```bash
docker compose --profile pro up --abort-on-container-exit
docker compose --profile pro down
```

## 🏗️ Building the Image (Maintainers)

To rebuild and push this image to Docker Hub, use the provided `build-image` script. The script uses Docker Buildx to compile strictly for `linux/amd64` (to maintain Android SDK binary compatibility) and performs an aggressive system prune afterwards to keep the build node clean.

```bash
chmod +x build-image
./build-image
```


---

## 🧪 Headless Non-Root QA Image (`sinfallas/base-flutter` via `Dockerfile-base`)

In addition to the Android APK/AAB builder (`Dockerfile`), this repository provides [`Dockerfile-base`](Dockerfile-base) for building the lightweight, headless, multi-architecture (`linux/amd64` + `linux/arm64`) **QA-11X Rule Zero** image `sinfallas/base-flutter` (`:3.50`, `:stable`, `:latest`, licensed `GPL-2.0-only`).

### Stack & Offline Guarantees (`Dockerfile-base`)
* **Base:** `debian:trixie-slim` with default non-root user `10001:10001` (`appuser`), `HOME=/tmp`, `FLUTTER_ROOT=/opt/flutter`, `PUB_CACHE=/pub-cache`.
* **Flutter / Dart:** Flutter `3.50.1` (`stable`), `flutter_tester` and `sky_engine` pre-cached (`--universal --linux`), and `/opt/flutter/bin/cache/lockfile -> /tmp/flutter.lockfile` for `--read-only` root filesystems.
* **QA Tooling:** `dart format`, `dart analyze`, `flutter test --no-pub --coverage`, `lcov`, `libsqlite3-0` / `libsqlite3-dev` (FFI offline tests; with `sqlite3 ^3.x`, set `hooks.user_defines.sqlite3.source: system` in `pubspec.yaml` to bind the pre-installed system `libsqlite3.so` offline), and pre-activated `mutation_test` (`/usr/local/bin/mutation_test`).
* **SBOM (`pubspec.lock`):** Generate CycloneDX SBOM directly via Aqua Trivy (`trivy fs --format cyclonedx --output bom.json .`) without proprietary/non-existent Dart SBOM binaries.

### Local Build & Offline Verification (`example-base/`)

```bash
# Build headless QA image locally
DOCKER_BUILDKIT=1 docker build \
  --build-arg "BUILD_DATE=$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
  -f Dockerfile-base \
  -t sinfallas/base-flutter:3.50 \
  -t sinfallas/base-flutter:stable \
  -t sinfallas/base-flutter:latest .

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

# 2. Air-gapped & read-only QA execution (--network none --read-only)
docker run --rm --restart=no --network none --read-only \
  --tmpfs /tmp:rw,exec,nosuid,nodev \
  -u "$(id -u):$(id -g)" \
  -e HOME=/tmp \
  -e PUB_CACHE=/pub-cache \
  -v "$(pwd)/example-base:/workspace" \
  -v "${HOME}/.cache/qa-11x-pub:/pub-cache:ro" \
  -w /workspace \
  sinfallas/base-flutter:latest \
  bash -euo pipefail -c "dart format --output=none --set-exit-if-changed . && dart analyze --fatal-infos --fatal-warnings && flutter test --no-pub --coverage && lcov --summary coverage/lcov.info"
```

Copyright (C) 2026 Jesus Palencia <sinfallas@gmail.com> (Creado en Tecno Consultores)
