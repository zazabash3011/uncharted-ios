#!/usr/bin/env bash
# fetch_deps.sh OUT — collects what the engine lib needs (fmt, robin-map, xxhash,
# Vulkan-Headers, VMA, magic_enum, miniz, glslang, SPIRV-Headers, sirit).
# Usage: fetch_deps.sh /path/to/deps
set -euo pipefail
export GIT_TERMINAL_PROMPT=0
DEPS="$1"
mkdir -p "$DEPS"
cd "$DEPS"

clone () {
  local name="$1" url="$2" ref="${3:-}"
  if [ -d "$name" ]; then echo "have $name"; return 0; fi
  echo ">>> $name <- $url ${ref:+@ $ref}"
  if [ -z "$ref" ]; then
    git clone --depth 1 "$url" "$name"
  elif git clone --depth 1 --branch "$ref" "$url" "$name" 2>/dev/null; then
    :   # ref was a tag or branch
  else
    # ref is a commit SHA (or a tag that doesn't exist): full clone, then checkout
    rm -rf "$name"
    git clone "$url" "$name"
    git -C "$name" checkout "$ref" || echo "WARNING: could not check out '$ref' for $name; using default branch"
  fi
}

clone fmt             https://github.com/fmtlib/fmt                                      11.1.4
clone robin-map       https://github.com/Tessil/robin-map                                v1.3.0
clone XXHash          https://github.com/Cyan4973/xxHash                                 v0.8.2
clone VulkanHeaders   https://github.com/KhronosGroup/Vulkan-Headers                     v1.3.296
clone VulkanMemoryAl  https://github.com/GPUOpen-LibrariesAndSDKs/VulkanMemoryAllocator d1bb01e
clone magic_enum      https://github.com/Neargye/magic_enum                              v0.9.6
clone miniz           https://github.com/richgel999/miniz                                3.0.2
clone glslang         https://github.com/KhronosGroup/glslang                            14.3.0
clone SPIRVHeaders    https://github.com/KhronosGroup/SPIRV-Headers                      v1.3.290.0
clone sirit           https://github.com/shadps4-emu/sirit

# sirit vendors SPIRV-Headers as a submodule (externals/SPIRV-Headers).
# Try the proper submodule first, then fall back to the copy fetched above.
if [ ! -f "$DEPS/sirit/externals/SPIRV-Headers/CMakeLists.txt" ]; then
  git -C "$DEPS/sirit" submodule update --init --recursive --depth 1 || true
fi
if [ ! -f "$DEPS/sirit/externals/SPIRV-Headers/CMakeLists.txt" ]; then
  echo "sirit submodule unavailable, using SPIRVHeaders copy"
  rm -rf "$DEPS/sirit/externals/SPIRV-Headers"
  mkdir -p "$DEPS/sirit/externals"
  cp -R "$DEPS/SPIRVHeaders" "$DEPS/sirit/externals/SPIRV-Headers"
fi

echo "deps ready at $DEPS"
