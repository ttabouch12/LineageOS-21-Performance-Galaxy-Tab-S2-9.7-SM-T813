#!/system/bin/sh
# v12 "smart retention" daemon (all apps, usage-driven):
#  - learns which apps you open (am/wm_set_resumed_activity events) -> usage.txt "pkg count last_epoch"
#  - TOP apps (most used, last 14 days) are never killed by us; when RAM gets low we kill other cached 3rd-party apps first
#  - foreground app: audio/video/decoder threads niced up (renice -10). v12d: NO SCHED_FIFO - RT spread to the JIT pool
#    and preempted the UI thread (TikTok scroll 21-37% -> 18% without it)
#  - writes TOP list to /dev/t813_top for boostd (preload) and aotd (compile priority)
MODDIR=${0%/*}; LOG=$MODDIR/memd.log; U=$MODDIR/usage.txt; TOPN=5; LOWKB=600000
touch $U
log(){ [ $(wc -c < $LOG 2>/dev/null || echo 0) -gt 50000 ] && tail -c 10000 $LOG > $LOG.t && mv $LOG.t $LOG; echo "$(date '+%m-%d %H:%M:%S') $*" >> $LOG; }
avail(){ awk '/^MemAvailable/{print $2}' /proc/meminfo; }
# lmkd legacy minfree: cached apps die only when really low (was 400/500 MB -> killed TikTok in bg)
LMK="18432:0,23040:100,27648:200,32256:250,55296:900,80640:950"
lmkset(){ [ "$(getprop sys.lmk.minfree_levels)" = "$LMK" ] || { setprop sys.lmk.minfree_levels $LMK; setprop lmkd.reinit 1; }; }
mktop(){ now=$(date +%s); awk -v n=$now '$3>n-1209600{print $2, $1}' $U | sort -rn | head -$TOPN | awk '{print $2}' > /dev/t813_top.t && mv /dev/t813_top.t /dev/t813_top; }
bump(){ now=$(date +%s); awk -v p="$1" -v n=$now 'BEGIN{f=0} $1==p{$2++; $3=n; f=1} {print} END{if(!f) print p, 1, n}' $U > $U.t && mv $U.t $U; mktop; }
istop(){ grep -qx "$1" /dev/t813_top 2>/dev/null; }
trim(){ fg=$1; a0=$(avail); [ $a0 -gt $LOWKB ] && return; k=""
  for p in $(pm list packages -3 | cut -d: -f2); do [ "$p" = "$fg" ] && continue; istop $p && continue
    pidof $p >/dev/null 2>&1 || continue; am kill $p; k="$k $p"; done
  [ -n "$k" ] && log "trim avail ${a0}kB ->$(avail)kB killed:$k"; }
avprio(){ pid=$(pidof $1); pid=${pid%% *}; [ -z "$pid" ] && return
  for t in /proc/$pid/task/*; do c=""; read c < $t/comm 2>/dev/null || continue   # v14: builtin read, no fork per thread
    case "$c" in AudioTrack*|AAudio*|OboeCallback*|VOut*|*[Dd]ecod*|MediaCodec*|*Video*|ExoPlayer*|*Render*|*ender*hread*|vdec*|bvc2*)
      tid=${t##*/}; case " $done_t " in *" $tid "*) continue;; esac
      renice -n -10 -p $tid >/dev/null 2>&1; done_t="$done_t $tid";; esac; done; }
lmkset; mktop
( while :; do sleep 30; lmkset; done ) &
( done_t=""; lp=""; while :; do sleep 5; s=on; read s < /dev/t813_screen 2>/dev/null; [ "$s" = off ] && continue
    p=""; read p < /dev/t813_fg 2>/dev/null; [ -z "$p" ] && continue; [ "$p" = "$lp" ] || { lp=$p; done_t=""; }
    [ ${#done_t} -gt 1500 ] && done_t=""; avprio $p; done ) &
logcat -b events -T 1 -s wm_set_resumed_activity:I am_set_resumed_activity:I 2>/dev/null | while read l; do
  p=$(echo "$l" | grep -oE ',[a-zA-Z0-9_.]+/' | head -1 | tr -d ',/'); [ -z "$p" ] && continue
  [ "$p" = "$(cat /dev/t813_fg 2>/dev/null)" ] && continue
  echo $p > /dev/t813_fg
  case $p in com.android.launcher3|com.android.systemui|app.lawnchair) continue;; esac
  bump $p; trim $p
done
