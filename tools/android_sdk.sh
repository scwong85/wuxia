#!/usr/bin/env bash
# On a GitHub runner: adds what Godot 4.8 asks for to the Android SDK that is there, and tells Godot where it is.
set -euo pipefail
yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --install "platform-tools" "build-tools;36.1.0" "platforms;android-36" > /dev/null || true
test -x "$ANDROID_HOME/build-tools/36.1.0/apksigner"
mkdir -p ~/.config/godot
cat > ~/.config/godot/editor_settings-4.8.tres <<EOF
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME_17_X64"
export/android/android_sdk_path = "$ANDROID_HOME"
EOF
