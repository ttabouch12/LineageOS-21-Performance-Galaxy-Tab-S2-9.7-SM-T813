#!/system/bin/sh
# AOT daemon: keeps 3rd-party apps at 'speed' (Aurora/F-Droid installs land as 'verify' = interpreted+JIT)
MODDIR=${0%/*}; LOG=$MODDIR/aot.log
idle_ok() { dumpsys power | grep -q 'mWakefulness=Awake' && return 1; return 0; }
status() { dumpsys package dexopt | grep -A3 "\[$1\]" | grep -m1 -o 'status=[a-z-]*'; }
sleep 300; last_night=""
while true; do
  [ -f $MODDIR/aot.pause ] && { sleep 600; continue; }
  [ $(wc -c < $LOG 2>/dev/null || echo 0) -gt 200000 ] && tail -c 50000 $LOG > $LOG.t && mv $LOG.t $LOG
  if idle_ok; then
    for p in $(pm list packages -3 | cut -d: -f2) com.android.launcher3 com.android.inputmethod.latin com.android.systemui com.android.webview; do
      case "$(status $p)" in status=speed) continue;; esac  # speed-profile w/o profiles == interpreted: recompile
      idle_ok || break
      echo "$(date '+%m-%d %H:%M') compile $p" >> $LOG; nice -n 19 cmd package compile -m speed -f $p 2>&1 | cat >> $LOG  # pipe: system_server cannot write to a /data/adb fd (FAILED_TRANSACTION)
    done
  fi
  # nightly bg-dexopt removed: with broken JIT profiles it downgrades speed -> empty speed-profile (Ampere)
  sleep 1200
done
