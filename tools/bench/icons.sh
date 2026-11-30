#!/system/bin/sh
# icons.sh: open app drawer, print bounds of bench app icons
input keyevent 224; input keyevent 3; sleep 1
input swipe 768 1600 768 300 300; sleep 2
uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
tr '>' '\n' < /sdcard/ui.xml | grep -iE 'text="(TikTok|YouTube|Chrome)"' | grep -oE 'text="[^"]+"|bounds="[^"]+"' | paste -d' ' - -
tr '>' '\n' < /sdcard/ui.xml | grep -oE 'text="[^"]+"' | head -25 | tr '\n' ' '
input keyevent 3
