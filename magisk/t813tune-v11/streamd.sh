#!/system/bin/sh
# v10s: "Lite display" QS tile (com.t813.litetile) + automatic stream mode.
# Tile ON  -> UI rendered at 75% (1152x1536 @240dpi), upscaled by display HW (less GPU/RAM).
# Artemis/Moonlight in front -> always native 1536x2048 (Apollo matches client res = sharp),
#   AOT compile paused (aotd + dex2oat stopped), cached apps trimmed. Leaving it restores all.
MODDIR=${0%/*}; F=/data/data/com.t813.litetile/files/lite; S=/dev/t813_stream
LW=1152x1536; LD=240; cur=""
apply(){ [ "$1" = "$cur" ] && return; cur=$1
  if [ $1 = lite ]; then wm size $LW; wm density $LD; else wm size reset; wm density reset; fi; }
sig(){ for p in $(pidof dex2oat64 dex2oat 2>/dev/null); do kill -$1 $p; done; }
stream_on(){ echo on > $S; touch $MODDIR/aot.pause; sig STOP
  n=$(cut -d. -f1 /proc/uptime); [ $((n - ${lastkill:-0})) -gt 60 ] && { am kill-all; lastkill=$n; }; }
stream_off(){ echo off > $S; rm -f $MODDIR/aot.pause; sig CONT; }
echo off > $S; rm -f $MODDIR/aot.pause
( logcat -b events -T 1 -s wm_set_resumed_activity:I 2>/dev/null | while read l; do
    case "$l" in
      *com.limelight.noir/*|*com.vmdroid.stream/*|*com.limelight/*) [ "$(cat $S)" = on ] || stream_on;;
      *) [ "$(cat $S)" = on ] && stream_off;;
    esac; done ) &
while :; do
  if [ "$(cat $S 2>/dev/null)" = on ] || [ ! -f $F ]; then apply full; else apply lite; fi
  sleep 1
done