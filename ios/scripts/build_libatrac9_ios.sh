#!/usr/bin/env bash
# build_libatrac9_ios.sh OUT_DIR — builds LibAtrac9 as a static iOS arm64 lib.
# Produces OUT_DIR/include/libatrac9.h and OUT_DIR/lib/libatrac9.a
# (the layout build_engine.sh expects for its ATRAC9 argument).
set -euo pipefail

OUT="${1:?usage: build_libatrac9_ios.sh OUT_DIR}"
SRC="$OUT/src"
BUILD="$OUT/build"

rm -rf "$SRC" "$BUILD"
mkdir -p "$OUT"
git clone --depth 1 https://github.com/Thealexbarney/LibAtrac9 "$SRC"

# Upstream's C/ folder has no CMakeLists.txt, so supply one.
cat > "$SRC/C/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.10)
project(atrac9 C)
file(GLOB ATRAC9_SRC "${CMAKE_CURRENT_SOURCE_DIR}/src/*.c")
add_library(atrac9 STATIC ${ATRAC9_SRC})
set_target_properties(atrac9 PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_include_directories(atrac9 PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/src")
EOF

cmake -S "$SRC/C" -B "$BUILD" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_SYSTEM_NAME=iOS \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=16.0 \
  -DCMAKE_OSX_ARCHITECTURES=arm64
ninja -C "$BUILD" atrac9

mkdir -p "$OUT/include" "$OUT/lib"
HDR="$(find "$SRC/C" -name libatrac9.h | head -n1)"
[ -n "$HDR" ] || { echo "libatrac9.h not found in clone"; exit 1; }
cp "$HDR" "$OUT/include/"
cp "$BUILD/libatrac9.a" "$OUT/lib/"

echo "atrac9 staged into $OUT"
ls -la "$OUT/include" "$OUT/lib"
