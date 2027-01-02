# Changelog

Todos los cambios notables de este proyecto se documentarán en este archivo.

El formato está basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/), y este proyecto se adhiere a [Semantic Versioning](https://semver.org/lang/es/).

## [1.4.2] - 2027-01-02

### Added
- Added repository governance and security documentation: `GOVERNANCE.md`, `CONTRIBUTING.md`, and `SECURITY.md`, explicitly documenting the `MIT (base-flutter) / MIT AND LicenseRef-Android-SDK (flutter-debug, flutter-builder)` licensing policy, third-party notices, `Rule Zero` hardening baseline, and GitHub Security Advisories workflow.
- Linked governance and security policies across `README*.md` and `DOCKERHUB-base.md, DOCKERHUB-debug.md, DOCKERHUB-builder.md`.

## [1.4.1] - 2027-01-02

### Changed
- Relicensed repository definitions, `Dockerfile*`, `build*.sh`, `README*.md`, and `DOCKERHUB*.md` from `GPL-2.0-only` to `MIT` and removed the contradictory legacy `COPYING` (`GPL-2.0-or-later`) file.
- Updated OCI image licenses to `MIT` (`sinfallas/base-flutter`) and `MIT AND LicenseRef-Android-SDK` (`sinfallas/flutter-debug`, `sinfallas/flutter-builder`).
- Preserved `/usr/share/doc/*/copyright` files in `Dockerfile` (`sinfallas/flutter-builder`) instead of deleting `/usr/share/doc/*`.
- Added explicit **Third-Party Image Software & Android SDK Notice** (including Google Android SDK License Agreement Section 3.4 terms for `flutter-debug` and `flutter-builder`).

## [1.4.0] - 2026-12-31

### 🚀 Añadido y Mejorado (Added & Changed)
* **Overviews independientes para Docker Hub:** Añadidos `DOCKERHUB-base.md`, `DOCKERHUB-debug.md` y `DOCKERHUB-builder.md`.
* **Actualización de Flutter `3.50.4` (Dart `3.14.4`):**
  * Actualizado `FLUTTER_VERSION` `3.50.3` → `3.50.4` con nuevos `FLUTTER_AMD64_SHA256` y `FLUTTER_GIT_SHA` verificados en `Dockerfile-base`, `Dockerfile-debug` y `Dockerfile`.
  * Actualizados `README.md`, `README-base.md`, `README-debug.md` y `README-builder.md`.

### 🐛 Corregido (Fixed)
* Añadido `TAR_OPTIONS="--no-same-owner"` (y `--no-same-owner` en `tar`) en `Dockerfile-base`, `Dockerfile-debug` y `Dockerfile` para que `flutter precache` extraiga artefactos con UIDs altos (`gradle-wrapper.tgz`, UID `397546`) sin fallar en entornos LXC sin privilegios o Docker rootless.
* Elevado `--timeout 15m` en la auditoría Trivy de `build-debug.sh` para evitar falsos timeouts (`5m`) al escanear los recursos del Android SDK (`5.9 GB`).

### 🔒 Seguridad (Security)
* Recompilada la familia completa (`sinfallas/base-flutter`, `sinfallas/flutter-debug`, `sinfallas/flutter-builder`) sobre paquetes de seguridad Debian Trixie actualizados (`linux-libc-dev >= 6.12.123-1`, resolviendo 48 CVEs `HIGH`/`CRITICAL`).

## [2026-12-18]

### 🚀 Añadido y Mejorado (Added & Changed)
* **Actualización de Flutter `3.50.3` y Gradle `9.9.4`:**
  * Actualizado `FLUTTER_VERSION` a `3.50.3` (Dart `3.14.3`) en `Dockerfile-base` (con nuevos `FLUTTER_AMD64_SHA256` y `FLUTTER_GIT_SHA`), `Dockerfile-debug` y `Dockerfile` (junto con `GRADLE_VERSION="9.9.4"`).
  * Endurecido `Dockerfile` (`sinfallas/flutter-builder`): verificación SHA-256 para Gradle `9.9.4`, Android Command-Line Tools `17093898` y Flutter `3.50.3`, eliminado `GIT_SSH_COMMAND` con `StrictHostKeyChecking=no`, sustituida la precarga fija de Gradle `9.3.1` por el warmup dinámico de Flutter `3.50.3`, añadido `SHELL ["-o", "pipefail"]`, `HEALTHCHECK` y metadatos OCI completos.
  * Actualizados `README.md`, `README-base.md`, `README-debug.md` y `README-builder.md` con las nuevas versiones y hashes.

### 🐛 Corregido (Fixed)
* **Resolución de 6 CVEs `HIGH` de Go `1.27.3` en `Dockerfile` (`ubuntu:26.04`):**
  * Eliminado el binario no utilizado `/usr/bin/pebble` (y `/var/lib/pebble`) embebido en `ubuntu:26.04` (`CVE-2026-97044`, `97047`, `97048`, `97049`, `97050`, `97053`).
* **Orquestación Multi-Arch y Etiquetas en `build.sh`:**
  * Reemplazada la compilación directa `amd64`-only en `build.sh` por la delegación ordenada a `./build-base.sh` (`sinfallas/base-flutter` multi-arch `:3.50`, `:stable`, `:latest`), `./build-debug.sh` (`sinfallas/flutter-debug` `:3.50`, `:stable`, `:latest`) y el target `release-builder` de `docker-bake.hcl` (`sinfallas/flutter-builder:latest`), evitando que los tags `:3.50` y `:stable` queden desactualizados.

## [2026-12-03]

### 🚀 Añadido y Mejorado (Added & Changed)
* **Nueva Imagen No-Root de Depuración USB Android (`Dockerfile-debug` → `sinfallas/flutter-debug`):**
  * Creada `Dockerfile-debug` (`linux/amd64`, `USER 10001:10001`) derivada de `sinfallas/base-flutter:3.50`, incorporando OpenJDK `21` headless (`JAVA_HOME`), Android Command-Line Tools `17093898` (verificado por SHA-256), `platform-tools` (`adb`), `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`, `cmake;3.22.1`, `usbutils` (`lsusb`), licencias Android preaceptadas, `flutter precache --android`, `GRADLE_OPTS` antithrashing y puntos de caché escribibles (`/gradle-cache`, `/pub-cache`, `/tmp/.android` en modo `1777`).
  * Purgados artefactos no utilizados (`lint-psi`/`bin/lint` y `setuptools`/`pip` embebidos en el Python interno del NDK), logrando `0` vulnerabilidades `HIGH`/`CRITICAL` en Trivy image y `0` misconfigurations en Trivy config.
* **Soporte de Depuración USB en Docker Compose (`docker-compose.yml`, `env.example`):**
  * Añadidos los perfiles `debug-usb` (servidor ADB en host + `network_mode: host`, recomendado) y `debug-usb-direct` (passthrough directo `/dev/bus/usb` con `device_cgroup_rules: ["c 189:* rmw"]` y grupo `plugdev`, sin `--privileged`), ambos no-root con `cap_drop: [ALL]` y `no-new-privileges:true`, y variables de entorno correspondientes en `env.example`.
* **Automatización de Build y Certificación (`docker-bake.hcl`, `build-debug.sh`):**
  * Añadidos los targets `validate-debug` y `release-debug` en `docker-bake.hcl` y creado el script `./build-debug.sh` (`--print`, `--check`, `--validate-only`, `--local`) con validación Compose, `adbkey`, `flutter doctor -v` y auditoría Trivy.
* **Documentación Multi-Imagen y Docker Hub (`README.md`, `README-base.md`, `README-debug.md`, `README-builder.md`):**
  * Creados los README dedicados para Docker Hub por imagen (`README-base.md`, `README-debug.md`, `README-builder.md`) y actualizado el `README.md` principal con la matriz completa, flujos y comandos de las tres imágenes.

### 🐛 Corregido (Fixed)
* **Resolución de Bloqueos de Compilación (`Swap Thrashing` y Descargas Silenciosas en Segundo Plano):**
  * **Control de Memoria JVM y Concurrencia de Gradle (`Dockerfile`, `docker-compose.yml`, `env.example`):** Definido `GRADLE_OPTS` y preconfigurado `/root/.gradle/gradle.properties` (`$GRADLE_USER_HOME/gradle.properties`) con `-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m`, `org.gradle.daemon=false`, `org.gradle.workers.max=2` y `org.gradle.caching=true`. Al tener mayor precedencia que el archivo `android/gradle.properties` del proyecto, neutraliza la reserva excesiva de memoria (`-Xmx8G -XX:MaxMetaspaceSize=4G`) generada por las plantillas de Flutter sin necesidad de modificar el código fuente de la aplicación.
  * **Separación de `GRADLE_HOME` y `GRADLE_USER_HOME` (`Dockerfile`):** Corregida la colisión de rutas separando la instalación del binario de Gradle (`GRADLE_HOME="/opt/gradle"`) del directorio de caché y distribuciones del Wrapper (`GRADLE_USER_HOME="/root/.gradle"`).
  * **Compatibilidad de Java con Kotlin DSL y Gradle Wrapper (`Dockerfile`):** Ajustado `JAVA_VERSION` de `26` a `21` (OpenJDK 21 LTS), exportado `JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"` y vinculado en Flutter mediante `flutter config --jdk-dir=$JAVA_HOME`, garantizando compatibilidad total con el plugin Gradle de Flutter (`kotlin("jvm") 2.2.20`), Gradle `9.3.1` / `9.7.1`, AGP `9.1.0` y Kotlin `2.4.0`.

### 🚀 Añadido y Mejorado (Added & Changed)
* **Aceleración de Descargas Multihilo (`aria2c`) y Descompresión Paralela (`pixz`) en `Dockerfile`:**
  * Sustituido `curl` (1 sola conexión TCP) por `aria2c -x 16 -s 16 -k 1M --file-allocation=none` para las descargas de Gradle (`gradle-9.7.1-bin.zip`), Android Command-Line Tools (`android_tools.zip`), Flutter SDK (`flutter.tar.xz`) y la distribución del Gradle Wrapper (`gradle-9.3.1-all.zip`).
  * Incorporada descompresión multihilo con `tar -I pixz -xf flutter.tar.xz` y eliminado el comando interno redundante `flutter update-packages`.
* **Preinstalación Completa del Toolchain Android y Actualización a Flutter 3.47.9 (`Dockerfile`):**
  * Actualizado `FLUTTER_VERSION` de `3.47.4` a `3.47.9` (última versión del canal estable).
  * Incorporados `ANDROID_VERSION="36"`, `ANDROID_BUILD_TOOLS_VERSION="36.0.0"`, `ANDROID_NDK_VERSION="28.2.13676358"` y `CMAKE_VERSION="3.22.1"` para evitar la descarga en vivo de más de 1.5 GB durante la compilación.
  * Añadido paso de calentamiento (`warmup`) durante la construcción de la imagen (`flutter create /tmp/warmup && ./gradlew help --no-daemon`) con `gradle-9.3.1-all.zip` predescargado vía `aria2c` para dejar precompilado el plugin Gradle de Flutter dentro de la imagen.
* **Persistencia de Cachés y Trazabilidad en Docker Compose (`docker-compose.yml`, `env.example`):**
  * Añadidos los volúmenes `gradle-cache:/root/.gradle`, `pub-cache:/root/.pub-cache` y `android-sdk-cache:/usr/local/android-sdk` para conservar artefactos y posibles descargas futuras de SDK/NDK adicionales entre ejecuciones efímeras.
  * Añadidos valores por defecto seguros en variables de entorno (`${hostname:-flutter_ci_runner}`, `${pull_policy:-always}`) y el flag `--verbose` (`-v`) en `flutter build apk` y `flutter build appbundle` para exponer el progreso detallado en consola.
* **Documentación (`README.md`):**
  * Actualizada la tabla de versiones del stack, la plantilla de `.env`, la configuración de `docker-compose.yml` (omitiendo `-v` en `docker compose down` para preservar las cachés de compilación) y corregido el nombre del script de construcción de imagen a `./build-image`.
