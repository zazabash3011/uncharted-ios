#!/usr/bin/env bash
# fetch_moltenvk.sh OUTDIR — build MoltenVK for iOS from the pinned source tag.
# Verbose + diagnostic version, to expose the hidden xcodebuild error.
set -euo pipefail
OUT="$1"; mkdir -p "$OUT"
TAG="v1.2.10"

echo "=== Xcode diagnostics ==="
xcode-select -p || true
xcodebuild -version || true
xcodebuild -showsdks || true
ls /Applications | grep -i xcode || true
echo "========================="

if [ ! -f "$OUT/MoltenVK_built" ]; then
  SRC="$OUT/MoltenVK-src"
  rm -rf "$SRC"
  git clone --depth 1 --branch "$TAG" https://github.com/KhronosGroup/MoltenVK.git "$SRC"
  cd "$SRC"

  # Show the real flags this tag supports (in case --v is named differently)
  ./fetchDependencies --help 2>&1 | head -40 || true

  LOG="$OUT/fetchDependencies.log"
  set +e
  ./fetchDependencies --ios --v 2>&1 | tee "$LOG"
  STATUS=${PIPESTATUS[0]}
  set -e

  if [ "$STATUS" -ne 0 ]; then
    echo "=== fetchDependencies failed (exit $STATUS) ==="
    echo "--- Lines mentioning errors in main log ---"
    grep -n -i -E "error:|fatal|failed|not found|unable|requires" "$LOG" | tail -n 60 || true
    echo "--- Other log files written by the build ---"
    find . \( -name "*.log" -o -name "*.xcresult" \) -not -path "./External/*/.git/*" 2>/dev/null | head -20
    find . -name "*.log" -type f -not -path "./External/*/.git/*" -print -exec tail -n 80 {} \; 2>/dev/null || true
    exit "$STATUS"
  fi

  make ios

  XCF=$(find Package/Release -name "MoltenVK.xcframework" | head -n1 || true)
  [ -n "$XCF" ] || { echo "error: MoltenVK.xcframework not found after build"; exit 1; }
  echo "Built xcframeworks:"
  find Package/Release -name
