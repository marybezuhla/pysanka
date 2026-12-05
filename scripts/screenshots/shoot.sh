#!/usr/bin/env bash
# Takes the store screenshots on a running emulator (no hardware keyboard): installs the debug APK, makes
# Pysanka the phone's keyboard, goes through its two setup steps as a person would (choosing the Beeswax and
# Spruce themes, as in the other apps) and turns the clipboard history on; then photographs the eight store
# screens in Ukrainian and in English into fastlane/.../phoneScreenshots: typing with suggestions, word
# translation, the encrypted clipboard, lists and to-dos, the on-device AI panel, typing at night, the themes,
# privacy. The text is typed into DemoActivity, a plain chat window with invented messages (debug build only).
# The keyboard's own buttons are not in the accessibility tree, so they are tapped by place (Pixel 6, 1080×2400).
# Then, for review only (review/, never in the store): the other buttons above the keys, a large font, a tablet.
#   bash scripts/screenshots/shoot.sh path/to/app-debug.apk
set -euo pipefail
APK="$1"; PKG=ua.pysanka.debug; IME="$PKG/dev.patrickgold.florisboard.FlorisImeService"
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/../.."; TMP="$(mktemp -d)"

adb install -r "$APK" 2>&1 | tail -1
adb shell pm list packages | grep -q "$PKG" || { echo "::error::Pysanka did not install"; exit 1; }
# The new keyboard shows up in the input-method list a moment after the install
for i in $(seq 1 15); do adb shell ime list -a -s | grep -q "$IME" && break; sleep 2; done
adb shell ime enable "$IME"; adb shell ime set "$IME"
adb shell settings put secure show_ime_with_hard_keyboard 1
adb shell settings put system time_12_24 24
adb shell settings put global sysui_demo_allowed 1
demo() { adb shell am broadcast -a com.android.systemui.demo -e command "$@" >/dev/null; }
statusbar() { demo enter; demo clock -e hhmm 1405; demo battery -e level 100 -e plugged false; demo network -e wifi show -e level 4; demo network -e mobile show -e level 4; demo notifications -e visible false; }

dump() { adb shell rm -f /sdcard/ui.xml >/dev/null 2>&1 || true; rm -f "$TMP/ui.xml"; adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$TMP/ui.xml" >/dev/null 2>&1 || true; }
tap() {
  for i in 1 2 3 4 5; do
    dump
    if XY=$(python3 "$HERE/find.py" "$TMP/ui.xml" "$1"); then adb shell input tap $XY; sleep 2; return 0; fi
    sleep 2
  done
  echo "::error::'$1' not found on screen"; grep -o 'text="[^"]\{1,40\}' "$TMP/ui.xml" | head -40 || true; return 1
}
tap_if() { dump; if XY=$(python3 "$HERE/find.py" "$TMP/ui.xml" "$1"); then adb shell input tap $XY; sleep 2; fi; return 0; }
shot() { sleep 2; adb exec-out screencap -p > "$OUT/$1.png"; echo "shot $LANG_DIR/$1"; }
swipe_up() { adb shell input swipe 540 1900 540 700 800; sleep 2; }
# The chat window is in Pysanka's own package: it is restarted without stopping the package, which would
# stop the keyboard too (Android then falls back to another one); Pysanka is chosen again every time.
chat() {
  adb shell ime set "$IME" >/dev/null
  adb shell am start -W --activity-clear-task -n $PKG/ua.pysanka.DemoActivity --es scene "$1" >/dev/null; sleep 6
}
settings() { adb shell am start -W --activity-clear-task -n $PKG/dev.patrickgold.florisboard.SettingsLauncherAlias >/dev/null; sleep 5; }
# The buttons above the keys, by place: «›» opens the row (AI, translation, lists, …)
BAR_Y=1621; OPEN_X=54; AI_X=175; TRANSLATE_X=289; LISTS_X=407; SWAP_X=525; SCAN_X=643; CAMERA_X=764; MORE_X=882
bar() { adb shell input tap "$1" $BAR_Y; sleep 3; }
s() { grep -ho "name=\"$2\">[^<]*" "$ROOT/app/src/main/res/$1/"strings*.xml | head -1 | cut -d'>' -f2 | sed "s/\\\\'/'/g"; }

locale() {
  adb root >/dev/null; sleep 3
  adb shell "setprop persist.sys.locale $1; setprop ctl.restart zygote"; sleep 10; adb wait-for-device
  for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 3; done; sleep 15
  statusbar; adb shell cmd uimode night no >/dev/null; adb shell ime set "$IME" >/dev/null
}

# Once: the two setup steps, the themes, the clipboard history (all in Ukrainian; they stay for English)
OUT="$TMP"; LANG_DIR=setup
locale uk-UA
settings
# Step two is already done when Android took Pysanka at once; otherwise through the keyboard picker
tap_if "$(s values-uk setup__select_ime__switch_keyboard_btn)"; tap_if "Pysanka Debug"; sleep 2
tap "Віск"; swipe_up; tap "Смерека"; swipe_up; tap "$(s values-uk setup__finish_up__finish_btn)"
tap "$(s values-uk pysanka__settings__clipboard)"; tap "$(s values-uk pysanka__clipboard__history)"

run() {
  local RES="$2"; LANG_DIR="$1"
  OUT="$ROOT/fastlane/metadata/android/$LANG_DIR/images/phoneScreenshots"; rm -rf "$OUT"; mkdir -p "$OUT"
  # A few invented items copied while Pysanka is on: the clipboard history has something to show
  chat clip; sleep 6
  chat chat; shot 01_typing
  chat translate; bar $OPEN_X; bar $TRANSLATE_X; sleep 2; shot 02_translate
  chat chat; bar $OPEN_X; bar $MORE_X; shot 03_more_candidate
  chat note; shot 04_lists
  chat chat; bar $OPEN_X; bar $AI_X; sleep 2; shot 05_ai
  adb shell cmd uimode night yes >/dev/null; chat chat; shot 06_typing_night; adb shell cmd uimode night no >/dev/null
  settings; tap "$(s $RES pysanka__settings__look)"; sleep 2; shot 07_themes
  settings; tap "$(s $RES pysanka__settings__privacy)"; sleep 2; shot 08_privacy
  # The other buttons above the keys, for choosing the clipboard picture (review only)
  local R="$ROOT/review"; mkdir -p "$R"
  for b in SWAP SCAN CAMERA; do chat chat; bar $OPEN_X; eval "bar \$${b}_X"; adb exec-out screencap -p > "$R/${LANG_DIR}_bar_$b.png"; echo "shot review/${LANG_DIR}_bar_$b"; done
  chat chat; adb shell input swipe 600 2000 600 1700 300; sleep 2; adb exec-out screencap -p > "$R/${LANG_DIR}_swipe_up.png"
}

run uk values-uk
locale en-US
# The keyboard to English: the globe key, once
chat chat; adb shell input tap 332 2196; sleep 2
run en-US values

# For review: a narrow phone with a large font, and a tablet by day and at night
OUT="$ROOT/review"; LANG_DIR=review; mkdir -p "$OUT"
adb shell settings put system font_scale 1.3; adb shell wm density 480
chat chat; shot narrow_big_font_typing; settings; shot narrow_big_font_settings
adb shell settings put system font_scale 2.0; chat chat; shot narrow_font_2x_typing
adb shell settings put system font_scale 1.0; adb shell wm size 1600x2560; adb shell wm density 320
chat chat; shot tablet_typing; settings; shot tablet_settings
adb shell cmd uimode night yes >/dev/null; chat chat; shot tablet_typing_night; adb shell cmd uimode night no >/dev/null
adb shell wm size 2560x1600; chat chat; shot tablet_landscape_typing
adb shell wm size reset; adb shell wm density reset
