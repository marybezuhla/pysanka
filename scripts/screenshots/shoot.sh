#!/usr/bin/env bash
# Pysanka store screenshots on an emulator. First pass: a look around (the keyboard, its panels and the
# settings), the pictures and the labels on screen printed for review; the eight store screens follow.
#   bash scripts/screenshots/shoot.sh path/to/app-debug.apk
set -euo pipefail
APK="$1"; PKG=ua.pysanka.debug; IME="$PKG/dev.patrickgold.florisboard.FlorisImeService"
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/../.."; TMP="$(mktemp -d)"
OUT="$ROOT/review"; mkdir -p "$OUT"

echo "APK ABIs: $(unzip -l "$APK" | grep -o 'lib/[^/]*/' | sort -u | tr '\n' ' ')"
adb install -r "$APK" 2>&1 | tail -3
adb shell pm list packages | grep pysanka || { echo "::error::Pysanka did not install"; exit 1; }
# The new keyboard shows up in the input-method list a moment after the install
for i in $(seq 1 15); do adb shell ime list -a -s | grep -q "$IME" && break; sleep 2; done
adb shell ime list -a -s
adb shell ime enable "$IME"; adb shell ime set "$IME"
# The on-screen keys even if Android thinks a keyboard is plugged in
adb shell settings put secure show_ime_with_hard_keyboard 1
adb shell settings put system time_12_24 24
adb shell settings put global sysui_demo_allowed 1
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }
demo enter; demo clock -e hhmm 1405; demo battery -e level 100 -e plugged false; demo notifications -e visible false

dump() { adb shell rm -f /sdcard/ui.xml >/dev/null 2>&1 || true; rm -f "$TMP/ui.xml"; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$TMP/ui.xml" >/dev/null 2>&1 || true; }
labels() { dump; echo "--- labels: $1"; grep -o '\(text\|content-desc\)="[^"]\{1,50\}"[^>]*bounds="[^"]*"' "$TMP/ui.xml" | sed -E 's/(text|content-desc)="([^"]*)".*bounds="([^"]*)"/\1=\2 @\3/' | grep -v '=$' | head -80 || true; }
shot() { sleep 2; adb exec-out screencap -p > "$OUT/$1.png"; echo "shot review/$1"; }
# The chat window is in Pysanka's own package: it is restarted without stopping the package, which would
# stop the keyboard too (Android then falls back to another one); Pysanka is chosen again every time.
chat() {
  adb shell ime set "$IME" >/dev/null
  adb shell am start -W --activity-clear-task -n $PKG/ua.pysanka.DemoActivity --es scene "$1" >/dev/null; sleep 6
  echo "keyboard: $(adb shell settings get secure default_input_method)"
}

adb root >/dev/null; sleep 3
adb shell "setprop persist.sys.locale uk-UA; setprop ctl.restart zygote"; sleep 10; adb wait-for-device
for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 3; done; sleep 15
demo enter; demo clock -e hhmm 1405; demo notifications -e visible false
adb shell ime set "$IME"
echo "IME: $(adb shell settings get secure default_input_method)"
chat chat; shot e1_chat; labels chat
chat clip; sleep 5; shot e2_clip; labels clip
chat note; shot e3_note; labels note
adb shell am start -W -n $PKG/dev.patrickgold.florisboard.SettingsLauncherAlias >/dev/null; sleep 6; shot e4_settings; labels settings
tapl() { dump; XY=$(python3 "$HERE/find.py" "$TMP/ui.xml" "$1") && { adb shell input tap $XY; sleep 3; return 0; }; echo "not found: $1"; return 1; }
tapl "Перемкнути клавіатуру" || true; tapl "Pysanka Debug" || true; sleep 2
# The default themes of the store pictures, as in Tarilka: Beeswax by day, Spruce at night
tapl "Віск" || true; adb shell input swipe 540 1900 540 900 800; sleep 2; tapl "Смерека" || true; shot e6_themes_chosen; labels themes
adb shell input swipe 540 1900 540 600 800; sleep 2; tapl "До налаштувань" || true; shot e7_settings_home
tapl "Буфер" || true; shot e8_clip_section; labels clip_section
tapl "Зберігати історію буфера" || true; shot e9_clip_on
echo "--- prefs files"; adb shell run-as $PKG find files shared_prefs -maxdepth 3 2>/dev/null | head -20 || true
echo "--- theme prefs"; adb shell run-as $PKG sh -c 'cat files/jetpref_datastore/* 2>/dev/null; cat files/*/*.json 2>/dev/null' | tr ',' '\n' | grep -i "theme" | head -20 || true
chat clip; sleep 6; shot f1_clip_chat
echo "--- theme log"; adb logcat -d | grep -iE "theme|snygg|extension|stylesheet" | tail -30 || true
adb shell input tap 60 1573; sleep 3; shot f2_expanded
adb shell input tap 60 1573; sleep 2
chat chat; shot f3_chat
adb shell cmd uimode night yes >/dev/null; chat chat; shot f4_chat_night; adb shell cmd uimode night no >/dev/null
