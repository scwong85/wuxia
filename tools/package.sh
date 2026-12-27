#!/usr/bin/env bash
# Builds the downloads: build/windows/wuxia-windows.zip and build/android/wuxia-android.apk. Usage: tools/package.sh [windows] [android]
# Needs the Godot export templates and zip. Android also needs an SDK with apksigner, named in the Godot editor settings.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
for what in "${@:-windows android}"; do for one in $what; do
	mkdir -p "build/$one"
	case "$one" in
		windows)
			"$godot" --headless --export-release Windows build/windows/Wuxia.exe
			# The library is for direct lines between friends. It has to stay beside the game.
			(cd build/windows && zip -q9 wuxia-windows.zip Wuxia.exe libwebrtc_native.windows.template_release.x86_64.dll) ;;
		android)
			key="$PWD/.github/android/test.keystore"
			GODOT_ANDROID_KEYSTORE_RELEASE_PATH="${ANDROID_KEY:-$key}" GODOT_ANDROID_KEYSTORE_RELEASE_USER="${ANDROID_KEY_USER:-androiddebugkey}" \
				GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${ANDROID_KEY_PASSWORD:-android}" \
				"$godot" --headless --export-release Android build/android/wuxia-android.apk ;;
	esac
done; done
ls -lh build/windows/*.zip build/android/*.apk 2>/dev/null || true
