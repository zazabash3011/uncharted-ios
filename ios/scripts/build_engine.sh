#!/usr/bin/env bash
# build_engine.sh MODE [DEPS SDL FFMPEG ATRAC9] — builds libbbios.a (iOS arm64) via CMake
# and stages every archive the SwiftUI app links into $UP/artifacts/engine.
#
#   lite — shim layer only (compat/start/appbridge/FEX-stub). No dep args needed.
#          This is the CI default so the IPA is green before Phase 1 lands.
#   full — + upstream runtime + vendored shadPS4 GPU subset; also builds fmt/glslang
#          from the fetched sources and requires third_party/fex for BB_WITH_FEX.
#
# Env: GITHUB_WORKSPACE (repo root), MOLTENVK_DIR (optional).
set -euo pipefail

MODE="${1:-lite}"
DEPS="${2:-}"; SDL="${3:-}"; FFMPEG="${4:-}"; ATRAC9="${5:-}"
UP="${GITHUB_WORKSPACE:-.}"
CORE="$UP/ios/core"
BUILD="$UP/build-engine"
DEP_BUILD="$BUILD/libbbios-deps"
OUT="$UP/artifacts/engine"
mkdir -p "$BUILD" "$OUT"

COMMON_FLAGS=(
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_SYSTEM_NAME=iOS
  -DCMAKE_OSX_DEPLOYMENT_TARGET=16.0
  -DCMAKE_OSX_ARCHITECTURES=arm64
  -G Ninja
)

if [ "$MODE" != "full" ]; then
  echo "== engine: LITE build (shim layer only) =="
  cmake -S "$CORE" -B "$BUILD" "${COMMON_FLAGS[@]}" \
    -DUPSTREAM_ROOT="$UP/upstream" \
    -DDEPS_DIR="${DEPS:-$UP/deps}"
  ninja -C "$BUILD" bbios
else
  echo "== engine: FULL build (upstream + vendored GPU subset) =="
  : "${DEPS:?full mode requires DEPS}" "${SDL:?full mode requires SDL}" \
    "${FFMPEG:?full mode requires FFMPEG}" "${ATRAC9:?full mode requires ATRAC9}"

  # -- stage dep headers where CMakeLists expects them -------------------------------
  # Searches for each library's marker header instead of guessing the layout, and
  # fails loudly (with a directory listing) if it is missing.
  mkdir -p "$DEP_BUILD/include"
  stage_headers () {   # ROOT MARKER, e.g. "$SDL" SDL3/SDL.h
    local root="$1" marker="$2" hit
    hit="$(find "$root" -path "*/$marker" 2>/dev/null | head -n1)"
    if [ -z "$hit" ]; then
      echo "ERROR: $marker not found under $root"
      ls -R "$root" 2>&1 | head -40
      exit 1
    fi
    cp -R "${hit%/$marker}"/. "$DEP_BUILD/include/"
  }
  stage_headers "$SDL"    SDL3/SDL.h
  stage_headers "$FFMPEG" libavcodec/avcodec.h
  stage_headers "$ATRAC9" libatrac9.h
  cp -R "$SDL"/build/include/. "$DEP_BUILD/include/" 2>/dev/null || true

  # -- stage dep static archives ----------------------------------------------------
  mkdir -p "$DEP_BUILD"
  cp "$SDL"/lib/*.a      "$DEP_BUILD/" 2>/dev/null || true
  cp "$ATRAC9"/lib/*.a   "$DEP_BUILD/" 2>/dev/null || true
  cp "$FFMPEG"/lib/*.a   "$DEP_BUILD/" 2>/dev/null || true

  # -- build fmt (full mode) --------------------------------------------------------
  if [ -d "$DEPS/fmt" ]; then
    cmake -S "$DEPS/fmt" -B "$DEPS/fmt/build-ios" "${COMMON_FLAGS[@]}" \
      -DFMT_TEST=OFF -DFMT_DOC=OFF -DBUILD_SHARED_LIBS=OFF \
      -DFMT_SYSTEM_HEADERS=ON -DFMT_INSTALL=OFF -DFMT_OS=OFF
    ninja -C "$DEPS/fmt/build-ios" fmt
    cp "$DEPS"/fmt/build-ios/libfmt.a
