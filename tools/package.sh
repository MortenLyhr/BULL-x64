#!/bin/sh
# Builds BULL's 64-bit game core with OpenCiv4's game-core CMake and packs the mod's zip, as the
# release workflow does on macOS and Linux:
#
#   tools/package.sh <openciv4-dll checkout> <Python 2.7 folder> <pybind11 2.9.2 folder> <out folder>
#
# Out: <out>/bull-x64-<system>.zip (Assets: BULL's art, Python and XML, the core, the licence).
# It stops if the core lacks a function the stock core exports, except those in
# tools/not-exported.txt (functions the engine never calls).
set -eu
GAMECORE=$1 PY=$2 PYBIND=$3 OUT=$4
HERE=$(cd "$(dirname "$0")/.." && pwd)
BUILD=$HERE/build
case $(uname -s)-$(uname -m) in
	Darwin-arm64) SYSTEM=macos-arm64 ;;
	Linux-x86_64) SYSTEM=linux-x64 ;;
	Linux-aarch64) SYSTEM=linux-arm64 ;;	# (not released; for trying the script in a container)
	*) echo "use the workflow's Windows job on Windows" >&2; exit 1 ;;
esac

cmake -S "$GAMECORE" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release -DOC4_PYTHON27_DIR="$PY" \
	-DOC4_PYBIND11_DIR="$PYBIND" -DOC4_MOD_SOURCE_DIR="$HERE/SDK" -DOC4_MOD_DEFINITIONS=_MOD_AIAUTOPLAY
cmake --build "$BUILD" --target CvGameCoreDLL CvGameCoreDLL_mod

bull=$(ls "$BUILD"/mod/libCvGameCoreDLL-*.dylib "$BUILD"/mod/libCvGameCoreDLL-*.so 2>/dev/null | head -n 1)
CORE=$(basename "$bull")
stock=$(find "$BUILD" -name "$CORE" -not -path "*/mod/*" | head -n 1)
exports() {
	if [ "$SYSTEM" = macos-arm64 ]; then nm -gU "$1"; else nm -D --defined-only "$1"; fi | awk '{ print $3 }' | c++filt | sort -u
}
exports "$stock" > "$BUILD/stock.txt"
exports "$bull" > "$BUILD/bull.txt"
grep -v '^#' "$HERE/tools/not-exported.txt" | grep . | sort -u > "$BUILD/allowed.txt"
comm -23 "$BUILD/stock.txt" "$BUILD/bull.txt" | comm -23 - "$BUILD/allowed.txt" > "$BUILD/missing.txt"
if [ -s "$BUILD/missing.txt" ]; then
	echo "BULL's core lacks game-core functions the stock core exports:" >&2
	cat "$BUILD/missing.txt" >&2
	exit 1
fi

STAGE=$BUILD/stage
rm -rf "$STAGE" && mkdir -p "$STAGE" "$OUT"
cp -R "$HERE/Assets" "$STAGE/Assets"
cp "$bull" "$STAGE/Assets/$CORE"
cp "$HERE/LICENSE" "$STAGE/Assets/BULL-LICENSE.txt"
if [ "$SYSTEM" = macos-arm64 ]; then
	# Python through @rpath, as OpenCiv4's own game core names it: the engine's copy is used.
	install_name_tool -change "$(otool -L "$STAGE/Assets/$CORE" | awk '/libpython2.7/ { print $1 }')" @rpath/libpython2.7.dylib "$STAGE/Assets/$CORE"
	codesign --force --sign - "$STAGE/Assets/$CORE"
else
	patchelf --remove-rpath "$STAGE/Assets/$CORE"
fi
rm -f "$OUT/bull-x64-$SYSTEM.zip"
(cd "$STAGE" && zip -qrX "$OUT/bull-x64-$SYSTEM.zip" Assets)
echo "$OUT/bull-x64-$SYSTEM.zip"
