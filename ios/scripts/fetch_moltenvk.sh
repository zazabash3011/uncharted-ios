#!/usr/bin/env bash
# fetch_moltenvk.sh OUTDIR — build MoltenVK for iOS from the pinned source tag.
set -euo pipefail
OUT="$1"; mkdir -p "$OUT"
TAG="v1.2.10"

if [ ! -f "$OUT/MoltenVK_built" ]; then
  SRC="$OUT/MoltenVK-src"
  rm -rf "$SRC"
  git clone --depth 1 --branch "$TAG" https://github.com/KhronosGroup/MoltenVK.git "$SRC"
  cd "$SRC"
  ./fetchDependencies --ios
  make ios

  XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
  [ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found after build"; exit 1; }
  echo "Built xcframeworks:"
  find Package/Release -name "MoltenVK.xcframework"

  cd - >/dev/null
  mkdir -p "$OUT/MoltenVK"
  cp -R "$SRC/Package/Release/MoltenVK/." "$OUT/MoltenVK/"
  touch "$OUT/MoltenVK_built"
fi

echo "MoltenVK ready in $OUT/MoltenVK"
