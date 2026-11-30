#!/system/bin/sh
# ui.sh: dump visible texts + top activity (screencap broken on new ROM)
uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
grep -oE '(text|content-desc)="[^"]+"' /sdcard/ui.xml | sort -u | head -30
dumpsys activity activities | grep -m1 topResumedActivity
