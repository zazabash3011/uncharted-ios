#!/usr/bin/env bash
# fetch_moltenvk.sh OUTDIR - build MoltenVK for iOS from the pinned source tag.
set -euo pipefail
OUT="$1"; mkdir -p "$OUT"
TAG="v1.2.10"
SRC="$OUT/MoltenVK-src"
LOG="$OUT/fetchDependencies.log"

echo "=== Xcode diagnostics ==="
xcode-select -p || true
xcodebuild -version || true
echo "========================="

rm -rf "$SRC"
git clone --depth 1 --branch "$TAG" https://github.com/KhronosGroup/MoltenVK.git "$SRC"
cd "$SRC"

# Disable xcpretty so raw xcodebuild errors are not swallowed (macOS sed syntax)
sed -i '' 's|^XCPRETTY_PATH=.*|XCPRETTY_PATH=""|' fetchDependencies

STATUS=0
./fetchDependencies --ios -v > "$LOG" 2>&1 || STATUS=$?

if [ "$STATUS" -ne 0 ]; then
  echo "=== fetchDependencies failed (exit $STATUS) ==="
  echo "--- error lines ---"
  grep -n -E "error:|fatal error|BUILD FAILED|Command .* failed|clang: error|ld: " "$LOG" | head -n 60 || true
  echo "--- last 80 lines of log ---"
  tail -n 80 "$LOG"
  exit "$STATUS"
fi

tail -n 20 "$LOG"

make ios

XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
[ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found"; exit 1; }
find Package/Release -name "MoltenVK.xcframework"

mkdir -p "$OUT/MoltenVK"
cp -R Package/Release/MoltenVK/. "$OUT/MoltenVK/"
echo "MoltenVK ready in $OUT/MoltenVK"
