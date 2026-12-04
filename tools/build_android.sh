#!/usr/bin/env bash
# Build an installable Android APK. Requires on this machine:
#   - Godot 4.4 with export templates installed
#   - JDK 17  (java --version)
#   - Android SDK with platform 34 + build-tools (ANDROID_HOME set)
#   - a debug keystore (Godot's editor creates one on first setup)
#
# Usage: tools/build_android.sh [debug|release]
set -euo pipefail

MODE="${1:-debug}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	if [ -x ".tools/godot" ]; then
		GODOT="./.tools/godot"
	else
		echo "error: godot not found. Set GODOT=/path/to/godot or install it on PATH." >&2
		exit 1
	fi
fi

if [ -z "${ANDROID_HOME:-}" ] && [ -z "${ANDROID_SDK_ROOT:-}" ]; then
	echo "warning: ANDROID_HOME is not set. Godot's Android export will fail." >&2
fi
if ! command -v java >/dev/null 2>&1; then
	echo "warning: java not found on PATH. Godot's Android export needs JDK 17." >&2
fi

mkdir -p build
TARGET="build/gully-${MODE}.apk"

echo "== validating data =="
python3 tools/validate_data.py

echo "== exporting ($MODE) =="
"$GODOT" --headless --path . --export-"$MODE" "Android" "$TARGET"

if [ -f "$TARGET" ]; then
	echo "ok: $TARGET ($(du -h "$TARGET" | cut -f1))"
	echo "install: adb install -r $TARGET"
else
	echo "error: export reported success but $TARGET is missing" >&2
	exit 1
fi
