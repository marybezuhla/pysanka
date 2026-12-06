#!/usr/bin/env bash
# Takes the store screenshots on a running emulator (no hardware keyboard): installs the debug APK, makes
# Pysanka the phone's keyboard, goes through its two setup steps as a person would (choosing the Beeswax and
# Spruce themes, as in the other apps) and turns the clipboard history on; then photographs the eight store
# screens in Ukrainian and in English into fastlane/.../phoneScreenshots: typing with suggestions, the
# encrypted clipboard, privacy, lists and to-dos, emoji, typing at night, the themes, the settings.
# The text is typed into DemoActivity, a plain chat window with invented messages (debug build only).
# The keyboard's own buttons are not in the accessibility tree, so they are tapped by place (Pixel 6, 1080×2400).
# Then, for review only (review/, never in the store): a narrow phone with a large font and a tablet.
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
    anr; sleep 2
  done
  echo "::error::'$1' not found on screen"; grep -o 'text="[^"]\{1,40\}' "$TMP/ui.xml" | head -40 || true; return 1
}
# A slow start right after a restart can bring up «isn't responding»: it is waited out, never closed
anr() { for w in Wait Зачекати; do if XY=$(python3 "$HERE/find.py" "$TMP/ui.xml" "$w"); then echo "waited out a slow start"; adb shell input tap $XY; sleep 5; fi; done; }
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
# The buttons above the keys, by place: «›» opens the row of buttons, «⋯» the grid of all actions
BAR_Y=1621; OPEN_X=54; MORE_X=882; GRID_CLIPBOARD="408 2080"; GRID_EMOJI="672 2080"; GLOBE="332 2196"
# In the emoji panel: the «food and drink» tab (the chat is about a pie)
EMOJI_FOOD="486 1620"
kb() { adb exec-out screencap > "$TMP/kb.raw"; python3 "$HERE/keyboard.py" "$1" "$TMP/kb.raw"; }
# The row remembers whether it was open: read it off the screen and turn it the way the picture needs
row() { for i in 1 2 3; do [ "$(kb bar)" = "$1" ] && return 0; adb shell input tap $OPEN_X $BAR_Y; sleep 2; done; echo "::warning::the row did not turn $1"; }
grid() { row open; adb shell input tap $MORE_X $BAR_Y; sleep 3; adb shell input tap $1; sleep 3; }
s() { grep -ho "name=\"$2\">[^<]*" "$ROOT/app/src/main/res/$1/"strings*.xml | head -1 | cut -d'>' -f2 | sed "s/\\\\'/'/g"; }

# A screen lock, as on a real phone: the encrypted clipboard history keeps its key in the phone's
# keystore, which gives it only on a phone with a lock (without one the history never opens)
PIN=1590
adb shell locksettings set-pin "$PIN" >/dev/null
unlock_phone() {
  adb shell input keyevent KEYCODE_WAKEUP; sleep 1; adb shell wm dismiss-keyguard; sleep 2
  adb shell input text "$PIN"; adb shell input keyevent KEYCODE_ENTER; sleep 4
}
locale() {
  adb root >/dev/null; sleep 3
  adb shell "setprop persist.sys.locale $1; setprop ctl.restart zygote"; sleep 10; adb wait-for-device
  for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] && break; sleep 3; done; sleep 15
  unlock_phone; dump; anr
  statusbar; adb shell cmd uimode night no >/dev/null; adb shell ime set "$IME" >/dev/null
  keys_after_unlock
}
# A check, not only pictures: the keyboard started while the phone was still locked must show its keys
# after the unlock (as after a phone's reboot), with no restart of its own
keys_after_unlock() {
  [ "$(adb shell pm list packages $PKG | tr -d '\r')" = "package:$PKG" ] || return 0
  chat chat
  for i in $(seq 1 10); do [ "$(kb space)" -gt 0 ] && { echo "keys are there after the unlock"; return 0; }; sleep 2; done
  mkdir -p "$ROOT/review"; adb exec-out screencap -p > "$ROOT/review/no_keys_after_unlock.png" || true
  echo "::error::the keyboard has no keys after unlocking the phone"; exit 1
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
  # A few invented items in the clipboard history (put there by the chat window itself)
  chat clip; sleep 12
  chat chat; row closed; shot 01_typing
  chat chat; grid "$GRID_CLIPBOARD"; shot 02_clipboard
  settings; tap "$(s $RES pysanka__settings__privacy)"; sleep 2; shot 03_privacy
  chat note; row closed; shot 04_lists
  chat chat; grid "$GRID_EMOJI"; adb shell input tap $EMOJI_FOOD; sleep 2; shot 05_emoji
  adb shell cmd uimode night yes >/dev/null; chat chat; row closed; shot 06_typing_night; adb shell cmd uimode night no >/dev/null
  settings; tap "$(s $RES pysanka__settings__look)"; sleep 2; shot 07_themes
  settings; shot 08_settings
}

run uk values-uk
locale en-US
# The keyboard to English: the globe key, until the space bar's label changes
# (the phone was just restarted: the keyboard is given time to settle first)
chat chat; sleep 8; dump; anr; chat chat; row closed; W0=$(kb space)
for i in 1 2 3 4 5; do adb shell input tap $GLOBE; sleep 4; [ "$(kb space)" != "$W0" ] && break; done
[ "$(kb space)" != "$W0" ] || echo "::warning::the keyboard did not switch to English"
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
