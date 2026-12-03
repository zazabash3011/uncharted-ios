#!/usr/bin/env bash
# fetch_moltenvk.sh OUTDIR - build MoltenVK for iOS from the pinned source tag.
set -euo pipefail
OUT="$1"; mkdir -p "$OUT"
TAG="v1.2.10"
SRC="$OUT/MoltenVK-src"
LOG="$OUT/moltenvk-build.log"

echo "=== Xcode ==="
xcode-select -p
xcodebuild -version
echo "============="

rm -rf "$SRC"
git clone --depth 1 --branch "$TAG" https://github.com/KhronosGroup/MoltenVK.git "$SRC"
cd "$SRC"

# Disable xcpretty so raw xcodebuild errors are not swallowed (macOS sed syntax)
sed -i '' 's|^XCPRETTY_PATH=.*|XCPRETTY_PATH=""|' fetchDependencies

STATUS=0
{ ./fetchDependencies --ios -v && make ios; } > "$LOG" 2>&1 || STATUS=$?

if [ "$STATUS" -ne 0 ]; then
  echo "=== MoltenVK build failed (exit $STATUS) ==="
  grep -n -E "error:|fatal error|BUILD FAILED|clang: error|ld: " "$LOG" | head -n 40 || true
  echo "--- last 60 lines ---"
  tail -n 60 "$LOG"
  exit "$STATUS"
fi

XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
[ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found"; exit 1; }
find Package/Release -name "MoltenVK.xcframework"

mkdir -p "$OUT/MoltenVK"
cp -R Package/Release/MoltenVK/. "$OUT/MoltenVK/"
echo "MoltenVK ready in $OUT/MoltenVK"
