#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# SPDX-License-Identifier: MIT
# License: MIT
# Dedicated build, Android USB debug validation & Trivy audit script for Dockerfile-debug (sinfallas/flutter-debug)

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly IMAGE_NAME="sinfallas/flutter-debug"
readonly FLUTTER_MINOR="${FLUTTER_MINOR:-3.50}"
readonly DEBUG_BASE_IMAGE="${DEBUG_BASE_IMAGE:-sinfallas/base-flutter:${FLUTTER_MINOR}}"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"
readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly TRIVY_IMAGE="aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb"
readonly TRIVY_DB_REPOS="public.ecr.aws/aquasecurity/trivy-db:2,ghcr.io/aquasecurity/trivy-db:2,mirror.gcr.io/aquasec/trivy-db:2"
readonly TRIVY_JAVA_DB_REPOS="public.ecr.aws/aquasecurity/trivy-java-db:1,ghcr.io/aquasecurity/trivy-java-db:1,mirror.gcr.io/aquasec/trivy-java-db:1"

LOCAL_ONLY=0
VALIDATE_ONLY=0
PRINT_ONLY=0
CHECK_ONLY=0
BAKE_JOBS="${BAKE_JOBS:-2}"

usage() {
  cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones]

Opciones:
  --local          Compila Dockerfile-debug (linux/amd64), valida toolchain Android/ADB/Flutter + Trivy y etiqueta :${FLUTTER_MINOR}, :stable y :latest sin publicar.
  --validate-only  Compila y valida sin etiquetar ni publicar.
  --print          Muestra el plan resuelto de docker-bake.hcl para debug y sale.
  --check          Ejecuta docker buildx bake --check, docker compose config y trivy config sobre Dockerfile-debug.
  -j, --jobs N     Concurrencia máxima de Bake (por defecto: ${BAKE_JOBS}).
  -h, --help       Muestra esta ayuda.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --local)
      LOCAL_ONLY=1
      shift
      ;;
    --validate-only)
      VALIDATE_ONLY=1
      shift
      ;;
    --print)
      PRINT_ONLY=1
      shift
      ;;
    --check)
      CHECK_ONLY=1
      shift
      ;;
    -j | --jobs)
      if [[ $# -lt 2 || ! "$2" =~ ^[1-9][0-9]*$ ]]; then
        printf '\033[0;31mERROR: --jobs requiere un entero positivo.\033[0m\n' >&2
        exit 1
      fi
      BAKE_JOBS="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf '\033[0;31mERROR: Opción desconocida: %s\033[0m\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

readonly LOCAL_ONLY VALIDATE_ONLY PRINT_ONLY CHECK_ONLY BAKE_JOBS

CREATED_BUILDER=0
ACTIVE_TMP_DIR=""
# shellcheck disable=SC2329
limpiar_recursos_temporales() {
  docker image rm -f "${IMAGE_NAME}:validate-${FLUTTER_MINOR}" >/dev/null 2>&1 || true
  if [[ -n "$ACTIVE_TMP_DIR" && -d "$ACTIVE_TMP_DIR" ]]; then
    rm -rf "$ACTIVE_TMP_DIR" >/dev/null 2>&1 || true
  fi
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_recursos_temporales EXIT

if ! docker info >/dev/null 2>&1 || ! docker buildx version >/dev/null 2>&1; then
  printf '\033[0;31mERROR: Docker o docker buildx no están disponibles.\033[0m\n' >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/Dockerfile-debug" || ! -f "$BAKE_FILE" ]]; then
  printf '\033[0;31mERROR: Faltan Dockerfile-debug o docker-bake.hcl en %s.\033[0m\n' "$SCRIPT_DIR" >&2
  exit 1
fi

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
readonly CURRENT_DATE

auditar_trivy_config() {
  printf '\033[1;33m==> Auditando Dockerfile-debug con Trivy config...\033[0m\n'
  docker run --rm --restart=no --network none \
    -v "${SCRIPT_DIR}/Dockerfile-debug:/src/Dockerfile-debug:ro" \
    "$TRIVY_IMAGE" config \
    --file-patterns 'dockerfile:^Dockerfile-debug$' \
    --severity HIGH,CRITICAL \
    --exit-code 1 \
    /src
}

validar_compose() {
  if [[ -f "${SCRIPT_DIR}/docker-compose.yml" ]]; then
    printf '\033[1;33m==> Validando perfiles debug-usb y debug-usb-direct en docker-compose.yml...\033[0m\n'
    docker compose --profile debug-usb config >/dev/null
    docker compose --profile debug-usb-direct config >/dev/null
  fi
}

if [[ "$PRINT_ONLY" -eq 1 ]]; then
  env DEBUG_IMAGE_NAME="$IMAGE_NAME" DEBUG_BASE_IMAGE="$DEBUG_BASE_IMAGE" \
    FLUTTER_MINOR="$FLUTTER_MINOR" BUILD_DATE="$CURRENT_DATE" \
    docker buildx bake --file "$BAKE_FILE" --print validate-debug release-debug
  exit 0
fi

if [[ "$CHECK_ONLY" -eq 1 ]]; then
  env DEBUG_IMAGE_NAME="$IMAGE_NAME" DEBUG_BASE_IMAGE="$DEBUG_BASE_IMAGE" \
    FLUTTER_MINOR="$FLUTTER_MINOR" BUILD_DATE="$CURRENT_DATE" \
    docker buildx bake --file "$BAKE_FILE" --check validate-debug release-debug
  validar_compose
  auditar_trivy_config
  exit 0
fi

asegurar_builder() {
  if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap >/dev/null
    CREATED_BUILDER=1
  fi
  docker buildx inspect --bootstrap "$BUILDER_NAME" >/dev/null
}

validar_imagen() {
  local test_tag="$1"
  local host_uid host_gid source_label title_label tmp_dir
  host_uid="$(id -u)"
  host_gid="$(id -g)"

  printf '\033[1;33m==> Validando %s (no-root, JDK 21, Android SDK 36, ADB, precache Android, flutter doctor)...\033[0m\n' "$test_tag"
  source_label="$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}}' "$test_tag")"
  title_label="$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.title"}}' "$test_tag")"
  if [[ "$source_label" != "https://github.com/tecno-consultores/flutter-builder" ]]; then
    printf '\033[0;31mERROR: Label oci.source inesperado: %s\033[0m\n' "$source_label" >&2
    exit 1
  fi
  if [[ "$title_label" != "$IMAGE_NAME" ]]; then
    printf '\033[0;31mERROR: Label oci.title inesperado: %s\033[0m\n' "$title_label" >&2
    exit 1
  fi

  # 1. Verificación no-root air-gapped y read-only del toolchain completo
  docker run --rm --restart=no --network none --read-only \
    --tmpfs /tmp:rw,exec,nosuid,nodev \
    "$test_tag" bash -euo pipefail -c '
      [[ "$(id -u)" -eq 10001 ]]
      dart --version >/dev/null 2>&1
      java -version >/dev/null 2>&1
      javac -version >/dev/null 2>&1
      adb version >/dev/null 2>&1
      sdkmanager --version >/dev/null 2>&1
      lsusb --version >/dev/null 2>&1
      test -x /opt/flutter/bin/flutter
      test -x /opt/android-sdk/build-tools/36.0.0/aapt2
      /opt/android-sdk/build-tools/36.0.0/aapt2 version >/dev/null 2>&1
      test -x /opt/android-sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin/clang
      test -d /opt/android-sdk/platforms/android-36
      test -d /opt/android-sdk/ndk/28.2.13676358
      test -d /opt/android-sdk/cmake/3.22.1
      test -d /opt/flutter/bin/cache/artifacts/engine/android-arm64
      lcov --version >/dev/null
      mutation_test --help >/dev/null
    '

  # 2. Verificación con UID de host, generación de adbkey persistente y flutter doctor
  tmp_dir="$(mktemp -d)"
  ACTIVE_TMP_DIR="$tmp_dir"
  mkdir -p "${tmp_dir}/android-home" "${tmp_dir}/gradle-cache"

  docker run --rm --restart=no --network none \
    -u "${host_uid}:${host_gid}" \
    -e HOME=/tmp \
    -e ANDROID_USER_HOME=/tmp/.android \
    -e GRADLE_USER_HOME=/gradle-cache \
    -v "${tmp_dir}/android-home:/tmp/.android" \
    -v "${tmp_dir}/gradle-cache:/gradle-cache" \
    "$test_tag" bash -euo pipefail -c '
      adb start-server
      adb devices
      adb kill-server
      test -f /tmp/.android/adbkey
      doctor_out="$(flutter doctor -v)"
      printf "%s\n" "$doctor_out"
      if ! grep -Eq "Android toolchain - develop for Android devices" <<<"$doctor_out"; then
        echo "ERROR: flutter doctor no detectó Android toolchain" >&2
        exit 1
      fi
      if grep -Eq "^\[!\] Android toolchain|^\[✗\] Android toolchain" <<<"$doctor_out"; then
        echo "ERROR: Android toolchain presenta advertencias o errores en flutter doctor" >&2
        exit 1
      fi
    '

  rm -rf "$tmp_dir"
  ACTIVE_TMP_DIR=""

  printf '\033[1;33m==> Auditando %s con Trivy image (HIGH/CRITICAL = 0)...\033[0m\n' "$test_tag"
  docker run --rm --restart=no \
    -v /var/run/docker.sock:/var/run/docker.sock:ro \
    -v qa11x_trivy_cache:/root/.cache/trivy \
    "$TRIVY_IMAGE" image \
    --timeout 15m \
    --db-repository "$TRIVY_DB_REPOS" \
    --java-db-repository "$TRIVY_JAVA_DB_REPOS" \
    --severity HIGH,CRITICAL \
    --ignore-unfixed \
    --exit-code 1 \
    "$test_tag"
}

asegurar_builder
validar_compose
auditar_trivy_config

printf '\033[1;34m==> [1/3] Compilando %s (linux/amd64) con docker buildx bake...\033[0m\n' "$IMAGE_NAME"
env DEBUG_IMAGE_NAME="$IMAGE_NAME" DEBUG_BASE_IMAGE="$DEBUG_BASE_IMAGE" \
  FLUTTER_MINOR="$FLUTTER_MINOR" BUILD_DATE="$CURRENT_DATE" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" validate-debug

printf '\033[1;34m==> [2/3] Validando %s...\033[0m\n' "$IMAGE_NAME"
validar_imagen "${IMAGE_NAME}:validate-${FLUTTER_MINOR}"

if [[ "$LOCAL_ONLY" -eq 1 ]]; then
  docker tag "${IMAGE_NAME}:validate-${FLUTTER_MINOR}" "${IMAGE_NAME}:${FLUTTER_MINOR}"
  docker tag "${IMAGE_NAME}:validate-${FLUTTER_MINOR}" "${IMAGE_NAME}:stable"
  docker tag "${IMAGE_NAME}:validate-${FLUTTER_MINOR}" "${IMAGE_NAME}:latest"
  printf '\033[1;32m✔ Imagen local certificada y etiquetada como %s:%s, :stable y :latest.\033[0m\n' "$IMAGE_NAME" "$FLUTTER_MINOR"
  exit 0
fi

if [[ "$VALIDATE_ONLY" -eq 1 ]]; then
  printf '\033[1;32m✔ Validación local completada (--validate-only).\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [3/3] Publicando %s (linux/amd64)...\033[0m\n' "$IMAGE_NAME"
env DEBUG_IMAGE_NAME="$IMAGE_NAME" DEBUG_BASE_IMAGE="$DEBUG_BASE_IMAGE" \
  FLUTTER_MINOR="$FLUTTER_MINOR" BUILD_DATE="$CURRENT_DATE" \
  docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --jobs "$BAKE_JOBS" --push release-debug

printf '\033[1;32mfinalizado...\033[0m\n'
exit 0
