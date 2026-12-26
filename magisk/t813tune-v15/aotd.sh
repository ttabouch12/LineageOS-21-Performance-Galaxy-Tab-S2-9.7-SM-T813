#!/system/bin/sh
# v14 (v12c logic) AOT daemon (every app, every screen; per-app filter = measured winner from abtune.sh when present):
#  - small apps (base.apk <= 60 MB): full 'speed' (all code compiled)
#  - big apps (TikTok, YouTube, Chrome...): 'speed-profile' + app image (.art, A14 only builds it for profile filters;
#    measured TikTok cold 1.98 s vs 2.3-3.8 s on speed, odex 84 MB vs 1 GB); recompiled whenever the profile grows >20 %
#    so every screen you (or exer.sh) visited gets compiled. No profile yet -> 'speed' meanwhile.
#  - new installs/updates detected within 60 s and compiled immediately; TOP apps first; full sweep when screen off.
MODDIR=${0%/*}; LOG=$MODDIR/aot.log; SP=$MODDIR/sprof.txt; touch $SP
snap(){ dumpsys package dexopt > /dev/t813_dex 2>/dev/null; }   # v14: one dump per loop
status(){ grep -A3 "\[$1\]" /dev/t813_dex | grep -m1 -o 'status=[a-z-]*'; }
apksz(){ f=$(pm path $1 2>/dev/null | grep -m1 base.apk | cut -d: -f2); [ -f "$f" ] && stat -c %s "$f" || echo 0; }
profsz(){ s=0; for f in /data/misc/profiles/cur/0/$1/*.prof /data/misc/profiles/ref/$1/*.prof; do [ -f "$f" ] && s=$((s + $(stat -c %s "$f"))); done; echo $s; }  # all splits (Chrome keeps per-split profiles)
run(){ echo "$(date '+%m-%d %H:%M') compile $1 -> $2 ($3)" >> $LOG; nice -n ${4:-10} cmd package compile -m $2 -f $1 2>&1 | cat >> $LOG; }
comp(){ p=$1; st=$(status $p); [ -z "$st" ] && return
  ov=$(awk -v p=$p '$1==p{print $2}' $MODDIR/filters.txt 2>/dev/null)   # measured winner from abtune.sh
  if [ "$ov" = speed ]; then [ "$st" = status=speed ] || run $p speed "$st abtune" $2; return; fi
  if [ $(apksz $p) -gt 62914560 ]; then ps=$(profsz $p); last=$(awk -v p=$p '$1==p{print $2}' $SP); last=${last:-0}
    if [ $ps -gt 4096 ]; then
      # v14: refreshing an already compiled app is only done with the screen off (it made app starts 3x slower while it ran)
      [ "$st" = status=speed-profile ] && { idle_ok || return; }
      if [ $last = 0 ] || [ $ps -gt $((last * 12 / 10)) ]; then   # only when the profile really grew (no recompile loops)
        run $p speed-profile "$st prof=$ps last=$last" $2
        awk -v p=$p '$1!=p' $SP > $SP.t; echo "$p $ps" >> $SP.t; mv $SP.t $SP; fi
      return; fi
    return   # v14: JIT works on this ROM and a profile appears after a few minutes of use; full 'speed' of TikTok took 15+ min of all 8 cores and 1.1 GB
  fi
  case "$st" in status=speed|status=everything|status=speed-profile) return;; esac
  run $p speed "$st" $2; }
# v14: state file kept by boostd (dumpsys power per package cost 2.4 s of system_server CPU per loop)
idle_ok(){ s=on; read s < /dev/t813_screen 2>/dev/null; [ "$s" = off ]; }
sleep 120; old=$(pm list packages -3 | sort); n=0
while :; do
  [ -f $MODDIR/aot.pause ] && { sleep 300; continue; }
  [ $(wc -c < $LOG 2>/dev/null || echo 0) -gt 200000 ] && tail -c 50000 $LOG > $LOG.t && mv $LOG.t $LOG
  snap; new=$(pm list packages -3 | sort)
  for p in $(echo "$new" | grep -vxF "$old" | cut -d: -f2); do echo "$(date '+%m-%d %H:%M') NEW $p" >> $LOG; comp $p 0; done
  old=$new
  idle_ok && for p in $(cat /dev/t813_top 2>/dev/null); do comp $p 5; done
  n=$((n+1)); if [ $((n % 10)) = 1 ] || idle_ok; then
    for p in $(pm list packages -3 | cut -d: -f2) $(pm list packages -s -e | cut -d: -f2); do
      [ $((n % 10)) = 1 ] || idle_ok || break; comp $p 15; done; fi
  sleep 60
done
