#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")/.."
tools="$ANDROID_HOME/cmdline-tools/latest/bin"; adb="$ANDROID_HOME/platform-tools/adb"
mkdir -p build/p; touch build/.gdignore
export ANDROID_AVD_HOME="$HOME/.android/avd"; mkdir -p "$ANDROID_AVD_HOME"
sudo chmod 666 /dev/kvm
image="system-images;android-34;default;x86_64"
yes | "$tools/sdkmanager" --install emulator "$image" > /dev/null
echo no | "$tools/avdmanager" create avd --force --name check --package "$image" --device pixel_5 > /dev/null
"$ANDROID_HOME/emulator/emulator" -avd check -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 3072 > /dev/null 2>&1 &
(sudo apt-get update -qq; sudo apt-get install -y -qq imagemagick) > /dev/null 2>&1
sed -i 's|architectures/x86_64=false|architectures/x86_64=true|; s|architectures/arm64-v8a=true|architectures/arm64-v8a=false|' export_presets.cfg
cp export_presets.cfg /tmp/presets
godot --headless --import > /dev/null 2>&1
sed -i "/^architectures\/x86_64=true/a command_line/extra_args=\"--verbose -- scene=probe\"" export_presets.cfg
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/.github/android/test.keystore" GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
godot --headless --export-debug Android build/p/1.apk > /dev/null 2>&1
sleep 3; "$adb" start-server
timeout 180 "$adb" wait-for-device
for _ in $(seq 90); do [ "$("$adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
"$adb" shell settings put secure immersive_mode_confirmations confirmed
"$adb" install -r build/p/1.apk | tail -1
"$adb" logcat -c; "$adb" shell monkey -p io.github.scwong85.wuxia -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
for n in 0 1 2 3 4 5 6 7; do
	for _ in $(seq 40); do "$adb" logcat -d -s godot > log.txt; grep -q STEP$n log.txt && break; sleep 1; done
	sleep 4; "$adb" exec-out screencap -p > s.png
	convert s.png -resize 500x500 -quality 60 jpg:- | base64 -w 0 | sed "s/^/SCREEN$n /"; echo
done
"$adb" logcat -d -s godot | cut -c40-300 | grep -vE "Loading resource|extension" | awk '!seen[$0]++' | head -120 | sed 's/^/LOG /'
"$adb" emu kill
