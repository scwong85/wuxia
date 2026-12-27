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
n=0
for args in "scene=arena auto=1 detail=low" "scene=arena auto=1 detail=high" "scene=journey detail=low" "scene=journey detail=high"; do
	n=$((n+1)); cp /tmp/presets export_presets.cfg
	sed -i "/^architectures\/x86_64=true/a command_line/extra_args=\"-- $args\"" export_presets.cfg
	tools/package.sh android > /dev/null 2>&1
	mv build/android/wuxia-android.apk build/p/$n.apk
done
sleep 3; "$adb" start-server
timeout 180 "$adb" wait-for-device
for _ in $(seq 90); do [ "$("$adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
"$adb" shell settings put secure immersive_mode_confirmations confirmed
n=0
for args in "scene=arena auto=1 detail=low" "scene=arena auto=1 detail=high" "scene=journey detail=low" "scene=journey detail=high"; do
	n=$((n+1)); "$adb" wait-for-device; "$adb" install -r build/p/$n.apk | tail -1
	"$adb" logcat -c; "$adb" shell monkey -p io.github.scwong85.wuxia -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
	for _ in $(seq 40); do "$adb" logcat -d -s godot > log.txt; grep -q ARENA_READY log.txt && break; sleep 2; done
	sleep 8; "$adb" exec-out screencap -p > s.png; "$adb" logcat -d -s godot > log.txt
	echo "== $n $args"; cut -c40-240 log.txt | sort | uniq -c | sort -rn | grep -v extension | head -14
	convert s.png -resize 700x700 -quality 60 jpg:- | base64 -w 0 | sed "s/^/SCREEN$n /"; echo
	"$adb" shell am force-stop io.github.scwong85.wuxia
done
"$adb" emu kill
