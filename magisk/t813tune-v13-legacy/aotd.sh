#!/system/bin/sh
# AOT daemon v13 (legacy ROM: JIT off -> everything must be AOT 'speed'):
#  v13: screen state comes from /dev/t813_screen (kept by boostd from screen_toggled events), read with a shell builtin.
#       v10n called 'dumpsys power' once per package per loop: 17 calls = 2.4 s of system_server CPU every ~70 s,
#       each holding the PowerManagerService lock that every touch (userActivity) also takes.
#  - new installs / updates: compiled within 60 s (even with screen on)
#  - screen off: any 3rd-party/launcher/ime/systemui/webview app not at 'speed' gets compiled
#  - nightly 03:00-05:00: full pass over EVERY package incl. system apps
MODDIR=${0%/*}; LOG=$MODDIR/aot.log; S=/dev/t813_screen
snap(){ dumpsys package dexopt > /dev/t813_dex 2>/dev/null; }   # one dump per loop (dumpsys is ~1 s)
status(){ grep -A3 "\[$1\]" /dev/t813_dex | grep -m1 -o 'status=[a-z-]*'; }
comp(){ case "$(status $1)" in status=speed|status=everything|"") return 1;; esac
  echo "$(date '+%m-%d %H:%M') compile $1" >> $LOG; nice -n ${2:-10} cmd package compile -m speed -f $1 2>&1 | cat >> $LOG; }
idle_ok(){ if [ -r $S ]; then read s < $S; else dumpsys power | grep -q 'mWakefulness=Awake' && s=on || s=off; fi; [ "$s" = off ]; }
sleep 120; old=$(pm list packages -3 | sort); lastnight=""
while :; do
  [ -f $MODDIR/aot.pause ] && { sleep 300; continue; }
  [ $(wc -c < $LOG 2>/dev/null || echo 0) -gt 200000 ] && tail -c 50000 $LOG > $LOG.t && mv $LOG.t $LOG
  snap; new=$(pm list packages -3 | sort)
  for p in $(echo "$new" | grep -vxF "$old" | cut -d: -f2); do echo "$(date '+%m-%d %H:%M') NEW $p" >> $LOG; comp $p 0; done
  old=$new
  # updates land as verify: check 3rd-party apps every loop (cheap status check, compile only if needed)
  for p in $(pm list packages -3 | cut -d: -f2); do if idle_ok || [ "$(status $p)" = status=verify ]; then comp $p 5; fi; done
  if idle_ok; then
    for p in com.android.launcher3 app.lawnchair com.android.inputmethod.latin com.android.systemui com.android.webview com.android.settings; do idle_ok || break; comp $p; done
  fi
  h=$(date +%H); d=$(date +%Y%m%d)
  if [ "$h" -ge 3 ] && [ "$h" -lt 5 ] && [ "$lastnight" != "$d" ]; then
    echo "$(date '+%m-%d %H:%M') NIGHTLY full pass" >> $LOG; snap
    for p in $(pm list packages -3 | cut -d: -f2) $(pm list packages -s -e | cut -d: -f2); do comp $p 15; done
    lastnight=$d; echo "$(date '+%m-%d %H:%M') NIGHTLY done" >> $LOG
  fi
  sleep 60
done
