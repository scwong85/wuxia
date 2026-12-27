#!/usr/bin/env bash
# On a GitHub runner: starts the game in an Android emulator and checks that it reads the hero of tools/carry_test.mjs.
# Usage: tools/android_check.sh <hero.json>   (with <hero.json>.sum beside it)
set -euo pipefail
cd "$(dirname "$0")/.."
hero="$1"; out=build/android_check; tools="$ANDROID_HOME/cmdline-tools/latest/bin"; adb="$ANDROID_HOME/platform-tools/adb"
mkdir -p "$out"; touch build/.gdignore
export ANDROID_AVD_HOME="$HOME/.android/avd"  # or the two tools below look in different places
mkdir -p "$ANDROID_AVD_HOME"
trap 'tail -25 "$out/emulator.txt"' EXIT
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm.rules > /dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
image="system-images;android-34;default;x86_64"
yes | "$tools/sdkmanager" --install emulator "$image" > /dev/null || true
echo no | "$tools/avdmanager" create avd --force --name check --package "$image" --device pixel_5
# swangle: the older swiftshader_indirect paints every 3D body black, whatever its material.
"$ANDROID_HOME/emulator/emulator" -avd check -no-window -no-audio -no-boot-anim -no-snapshot -gpu swangle_indirect -memory 3072 > "$out/emulator.txt" 2>&1 &
# The emulator has a PC's processor, so this build is made for that one. The runner's checkout is thrown away afterwards.
cp "$hero" data/carried_hero.json
sed -i 's|architectures/x86_64=false|architectures/x86_64=true|; s|architectures/arm64-v8a=true|architectures/arm64-v8a=false|' export_presets.cfg
sed -i '/^architectures\/x86_64=true/a command_line/extra_args="-- scene=journey load=res://data/carried_hero.json auto=1"' export_presets.cfg
godot --headless --import
tools/package.sh android
timeout 180 "$adb" wait-for-device
for _ in $(seq 150); do [ "$("$adb" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 2; done
"$adb" install -r build/android/wuxia-android.apk
"$adb" shell settings put secure immersive_mode_confirmations confirmed
sleep 25  # Right after starting, Android still brings up its home screen and can close what lies over it.
good=0
for round in 1 2 3 4 5; do
	"$adb" shell am force-stop io.github.scwong85.wuxia; sleep 2
	"$adb" logcat -c
	"$adb" shell monkey -p io.github.scwong85.wuxia -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
	for _ in $(seq 25); do "$adb" logcat -d -s godot > "$out/log.txt"; grep -q HERO_READ "$out/log.txt" && break; sleep 2; done
	if grep -q HERO_READ "$out/log.txt"; then good=$((good + 1)); else
		echo "Start $round did not work:"; "$adb" logcat -d | grep -iE "wuxia|godot|AndroidRuntime|lowmemory" | cut -c1-220 | tail -40
	fi
done
echo "$good of 5 starts worked."
sleep 25; "$adb" exec-out screencap -p > "$out/screen.png"
grep -vE "^-----" "$out/log.txt" | cut -c40-240 | sort | uniq -c | sort -rn | head -40
"$adb" logcat -d -s AndroidRuntime:E DEBUG:F libc:F | tail -30
"$adb" emu kill || true
# The picture as text, so that the log alone shows whether the game draws: base64 -d turns it back.
command -v convert > /dev/null || { sudo apt-get update -qq; sudo apt-get install -y -qq imagemagick; } > /dev/null
convert "$out/screen.png" -resize 600x600 -quality 55 jpg:- | base64 -w 0 | sed 's/^/SCREEN /'; echo
light="$(convert "$out/screen.png" -colorspace Gray -format '%[fx:round(mean*100)]' info:)"
echo "The picture is $light% light."
[ "$light" -gt 35 ] || { echo "Too dark for a world of paper."; exit 1; }
# Something the phone cannot draw would leave holes in the picture.
[ "$good" = 5 ] || exit 1
if grep -qE "linking failed|failed to compile" "$out/log.txt"; then echo "Some shaders do not work."; exit 1; fi
grep -q "HERO_READ $(cat "$hero.sum")" "$out/log.txt"
