#!/usr/bin/env bash
# Made by Sinfallas <sinfallas@gmail.com>
# SPDX-License-Identifier: MIT
# License: MIT
# Unified orchestrator for the Flutter image family:
#   1) sinfallas/base-flutter  (multi-arch :3.50, :stable, :latest via build-base.sh)
#   2) sinfallas/flutter-debug (amd64 :3.50, :stable, :latest via build-debug.sh)
#   3) sinfallas/flutter-builder (amd64 :latest via docker-bake.hcl release-builder)

set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  printf '\033[0;31mERROR: NO debe ejecutarse como root.\033[0m\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

readonly BAKE_FILE="${SCRIPT_DIR}/docker-bake.hcl"
readonly BUILDER_NAME="${BUILDER_NAME:-container-builder}"

MODE="release"
PASS_ARGS=()

for arg in "$@"; do
  case "$arg" in
    --print)
      MODE="print"
      PASS_ARGS+=("$arg")
      ;;
    --check)
      MODE="check"
      PASS_ARGS+=("$arg")
      ;;
    --arm64-check)
      MODE="arm64-check"
      PASS_ARGS+=("$arg")
      ;;
    --validate-only)
      MODE="validate-only"
      PASS_ARGS+=("$arg")
      ;;
    --local)
      MODE="local"
      PASS_ARGS+=("$arg")
      ;;
    -h | --help)
      cat <<EOF
Uso: ${BASH_SOURCE[0]} [opciones]

Orquesta el ciclo completo de las imágenes Flutter respetando dependencias:
  1. ./build-base.sh  -> sinfallas/base-flutter (:3.50, :stable, :latest multi-arch)
  2. ./build-debug.sh -> sinfallas/flutter-debug (:3.50, :stable, :latest amd64)
  3. release-builder  -> sinfallas/flutter-builder (:latest amd64)

Opciones compatibles:
  --print          Muestra los planes resueltos de Bake y sale.
  --check          Ejecuta validaciones estáticas (Bake + Compose + Trivy config) y sale.
  --arm64-check    Valida únicamente sinfallas/base-flutter en linux/arm64.
  --validate-only  Valida base-flutter y flutter-debug sin etiquetar ni publicar.
  --local          Compila, valida y etiqueta localmente sin publicar.
  -j, --jobs N     Concurrencia máxima de Bake (reenviado a sub-scripts).
  -h, --help       Muestra esta ayuda.
EOF
      exit 0
      ;;
    *)
      PASS_ARGS+=("$arg")
      ;;
  esac
done

CREATED_BUILDER=0
# shellcheck disable=SC2329 # invoked indirectly via EXIT trap
limpiar_builder() {
  if [[ "$CREATED_BUILDER" -eq 1 ]]; then
    docker buildx rm -f "$BUILDER_NAME" >/dev/null 2>&1 || true
    CREATED_BUILDER=0
  fi
}
trap limpiar_builder EXIT

asegurar_builder() {
  if ! docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
    docker buildx create --name "$BUILDER_NAME" --driver docker-container --bootstrap >/dev/null
    CREATED_BUILDER=1
  fi
}

CURRENT_DATE="${BUILD_DATE:-$(date -u +'%Y-%m-%dT%H:%M:%SZ')}"
export BUILD_DATE="$CURRENT_DATE"

printf '\033[1;34m==> [1/3] sinfallas/base-flutter (build-base.sh)...\033[0m\n'
"${SCRIPT_DIR}/build-base.sh" "${PASS_ARGS[@]+"${PASS_ARGS[@]}"}"

if [[ "$MODE" == "arm64-check" ]]; then
  printf '\033[1;32m==> Finalizado (--arm64-check solo aplica a sinfallas/base-flutter).\033[0m\n'
  exit 0
fi

printf '\033[1;34m==> [2/3] sinfallas/flutter-debug (build-debug.sh)...\033[0m\n'
"${SCRIPT_DIR}/build-debug.sh" "${PASS_ARGS[@]+"${PASS_ARGS[@]}"}"

case "$MODE" in
  print)
    printf '\033[1;34m==> [3/3] Plan de sinfallas/flutter-builder (release-builder)...\033[0m\n'
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --file "$BAKE_FILE" --print release-builder
    ;;
  check)
    printf '\033[1;34m==> [3/3] Validación Bake de sinfallas/flutter-builder (release-builder)...\033[0m\n'
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --file "$BAKE_FILE" --check release-builder
    ;;
  validate-only)
    printf '\033[1;34m==> [3/3] Omitiendo publicación de sinfallas/flutter-builder (--validate-only).\033[0m\n'
    ;;
  local)
    printf '\033[1;34m==> [3/3] Compilando sinfallas/flutter-builder:latest localmente...\033[0m\n'
    asegurar_builder
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --load release-builder
    ;;
  release)
    printf '\033[1;34m==> [3/3] Compilando y publicando sinfallas/flutter-builder:latest...\033[0m\n'
    asegurar_builder
    env BUILD_DATE="$CURRENT_DATE" docker buildx bake --builder "$BUILDER_NAME" --file "$BAKE_FILE" --push release-builder
    ;;
esac

printf '\033[1;32m==> Finalizado correctamente.\033[0m\n'
exit 0
