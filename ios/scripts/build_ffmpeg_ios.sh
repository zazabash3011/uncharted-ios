#!/usr/bin/env bash
# build_ffmpeg_ios.sh OUTDIR — static FFmpeg 7.1 for iOS (arm64), min iOS 16.0.
# Output: OUTDIR/include/lib*/...h and OUTDIR/lib/{libavcodec,libavformat,libavutil,
#         libswscale,libswresample}.a
#
# Decoding only, software only:
#  - VideoToolbox/AudioToolbox are off (FFmpeg 7.1's videotoolbox.c redefines
#    kCMVideoCodecType_HEVC/VP9, which the Xcode 26 SDK now defines -> build error).
#  - avfilter/avdevice, encoders, muxers and programs are off (the engine doesn't
#    link them), which also makes the build much faster.
#  - zlib/bzlib/lzma/iconv are off so the app link needs no extra system libraries.
set -euo pipefail

OUT="${1:?usage: build_ffmpeg_ios.sh OUT_DIR}"
FFMPEG_TAG="n7.1"
MIN_IOS="16.0"

SRC="$OUT/src"
BUILD="$OUT/build"

rm -rf "$SRC" "$BUILD" "$OUT/include" "$OUT/lib"
mkdir -p "$OUT" "$BUILD"

git clone --depth 1 --branch "$FFMPEG_TAG" https://git.ffmpeg.org/ffmpeg.git "$SRC" 2>/dev/null \
  || git clone --depth 1 --branch "$FFMPEG_TAG" https://github.com/FFmpeg/FFmpeg.git "$SRC"

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
CC_BIN="$(xcrun --sdk iphoneos -f clang)"
CFLAGS_IOS="-arch arm64 -isysroot $SDK -miphoneos-version-min=$MIN_IOS -fno-common"
LDFLAGS_IOS="-arch arm64 -isysroot $SDK -miphoneos-version-min=$MIN_IOS"

cd "$BUILD"
"$SRC/configure" \
  --prefix="$OUT" \
  --enable-cross-compile \
  --target-os=darwin \
  --arch=arm64 \
  --cc="$CC_BIN" \
  --as="$CC_BIN" \
  --extra-cflags="$CFLAGS_IOS" \
  --extra-ldflags="$LDFLAGS_IOS" \
  --enable-static --disable-shared \
  --enable-pic \
  --disable-programs --disable-doc --disable-debug --disable-stripping \
  --disable-avdevice --disable-avfilter \
  --disable-encoders --disable-muxers \
  --disable-network \
  --disable-videotoolbox --disable-audiotoolbox \
  --disable-avfoundation --disable-coreimage --disable-appkit \
  --disable-zlib --disable-bzlib --disable-lzma --disable-iconv

make -j"$(sysctl -n hw.ncpu)"
make install

# Keep only what the app links
rm -rf "$OUT/share" "$OUT/lib/pkgconfig"

[ -f "$OUT/include/libavcodec/avcodec.h" ] || { echo "ERROR: avcodec.h not installed"; exit 1; }
[ -f "$OUT/lib/libavcodec.a" ]            || { echo "ERROR: libavcodec.a not installed"; exit 1; }

echo "FFmpeg $FFMPEG_TAG (iOS arm64, static) staged into $OUT"
ls -la "$OUT/lib"
