#!/system/bin/sh
# abtune.sh [pkgs...]: per-app A/B of compiler filter: 'speed' vs 'speed-profile' (+app image).
# For each app: compile with filter, 1 warm-up launch, 3 cold launches (am start -W TotalTime), keep the faster.
# Winner written to $M/filters.txt ("pkg filter speed_ms sprof_ms") -> aotd honours it. Sound must be muted by caller.
M=/data/adb/modules/t813tune; F=$M/filters.txt; L=$M/abtune.log; touch $F
profsz(){ s=0; for f in /data/misc/profiles/cur/0/$1/*.prof /data/misc/profiles/ref/$1/*.prof; do [ -f "$f" ] && s=$((s + $(stat -c %s "$f"))); done; echo $s; }
cold(){ A=$(cmd package resolve-activity --brief $1 | tail -1); case "$A" in */*) ;; *) echo 0; return;; esac
  am force-stop $1; sleep 2; am start -W -n $A >/dev/null 2>&1; sleep 6       # warm-up (JIT/cache)
  t=0; i=0; while [ $i -lt 3 ]; do am force-stop $1; sleep 3
    v=$(am start -W -n $A 2>/dev/null | grep TotalTime | grep -oE '[0-9]+'); t=$((t + ${v:-99999})); sleep 6; i=$((i+1)); done
  am force-stop $1; input keyevent 3; echo $((t/3)); }
APPS=${*:-$(pm list packages -3 | cut -d: -f2) com.android.settings com.android.documentsui com.android.calculator2 com.android.deskclock org.lineageos.glimpse org.lineageos.etar com.android.contacts}
touch $M/aot.pause; input keyevent 224
for p in $APPS; do
  pm path $p >/dev/null 2>&1 || continue
  cmd package compile -m speed -f $p >/dev/null 2>&1; a=$(cold $p)
  if [ $(profsz $p) -gt 4096 ]; then cmd package compile -m speed-profile -f $p >/dev/null 2>&1; b=$(cold $p); else b=0; fi
  if [ $b -gt 0 ] && [ $b -lt $a ]; then w=speed-profile; else w=speed; cmd package compile -m speed -f $p >/dev/null 2>&1; fi
  awk -v p=$p '$1!=p' $F > $F.t; echo "$p $w $a $b" >> $F.t; mv $F.t $F
  echo "$(date '+%H:%M') $p speed=${a}ms speed-profile=${b}ms -> $w" >> $L
done
rm -f $M/aot.pause; echo "ABTUNE DONE $(date '+%H:%M')" >> $L
