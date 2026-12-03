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

echo "=== How fetchDependencies handles options and xcodebuild output ==="
grep -n -E "xcodebuild|quiet|/dev/null|\.log|XC_|--ios|-v\b" fetchDependencies | head -60 || true
echo "==================================================================="

STATUS=0
bash -x ./fetchDependencies --ios > "$LOG" 2>&1 || STATUS=$?

if [ "$STATUS" -ne 0 ]; then
  echo "=== fetchDependencies failed (exit $STATUS) ==="
  echo "--- xcodebuild commands that ran ---"
  grep -n "xcodebuild" "$LOG" | tail -n 10 || true
  echo "--- last 60 lines of log ---"
  tail -n 60 "$LOG"
  echo "--- other logs written under External/ ---"
  find External -maxdepth 6 \( -name "*.log" -o -name "*.xcresult" \) 2>/dev/null | head -20 || true
  find External -maxdepth 6 -name "*.log" -type f -exec sh -c 'echo "### $1"; tail -n 60 "$1"' _ {} \; 2>/dev/null | head -200 || true
  exit "$STATUS"
fi

make ios

XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
[ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found"; exit 1; }
find Package/Release -name "MoltenVK.xcframework"

mkdir -p "$OUT/MoltenVK"
cp -R Package/Release/MoltenVK/. "$OUT/MoltenVK/"
echo "MoltenVK ready in $OUT/MoltenVK"
