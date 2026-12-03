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

./fetchDependencies --help 2>&1 | head -40 || true

STATUS=0
./fetchDependencies --ios --v > "$LOG" 2>&1 || STATUS=$?
tail -n 150 "$LOG"

[ "$STATUS" -eq 0 ] || { echo "=== fetchDependencies failed (exit $STATUS) ==="; grep -n -i -E "error:|fatal|failed" "$LOG" | tail -n 60 || true; exit "$STATUS"; }

make ios

XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
[ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found"; exit 1; }
find Package/Release -name "MoltenVK.xcframework"

mkdir -p "$OUT/MoltenVK"
cp -R Package/Release/MoltenVK/. "$OUT/MoltenVK/"
echo "MoltenVK ready in $OUT/MoltenVK"
