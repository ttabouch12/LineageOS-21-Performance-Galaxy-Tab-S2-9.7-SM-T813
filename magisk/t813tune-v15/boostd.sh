#!/system/bin/sh
# v12 "flagship mode" boost daemon (all apps):
#  screen ON : CPU floors little 1.02 / big 1.19 GHz, GPU floor 432 MHz (v12d: no DDR floor - heat caused big-core throttling)
#  app launch: everything max for 4 s (CPU 1.57/1.96 GHz, GPU 720 MHz, DDR 7104 MB/s)
#  screen OFF: all floors released (battery); on screen ON: preload TOP apps' code into page cache
C=/sys/devices/system/cpu; K=/sys/class/kgsl/kgsl-3d0; U=/dev/t813_boost_until; S=/dev/t813_screen
BW=/sys/class/devfreq/0.qcom,cpubw/min_freq; MBW=/sys/class/devfreq/mincpubw/min_freq
glvl(){ i=0; for f in $(cat $K/gpu_available_frequencies); do [ $f -le $1 ] && { echo $i; return; }; i=$((i+1)); done; echo $((i-1)); }
GMIN=$(( $(echo $(cat $K/gpu_available_frequencies) | wc -w) - 1 )); G0=$(glvl 432000000)
LMAX=$(cat $C/cpu0/cpufreq/cpuinfo_max_freq); BMAX=$(cat $C/cpu4/cpufreq/cpuinfo_max_freq)
L0=1017600; B0=1190400; D0=805; DMAX=7104; DOFF=805   # v12d: cooler always-on floors (hot floors -> thermal cap 1.19 GHz on big cores); DDR max only in boosts
# v14: sched_boost is reference counted: take/release exactly once
SB=/proc/sys/kernel/sched_boost; SF=/dev/t813_sb_boost; rm -f $SF
sbon(){ [ -f $SF ] && return; touch $SF; echo 1 > $SB; }
sboff(){ [ -f $SF ] || return; rm -f $SF; echo 0 > $SB; }
setlvl(){ echo $1 > $C/cpu0/cpufreq/scaling_min_freq; echo $2 > $C/cpu4/cpufreq/scaling_min_freq; echo $3 > $K/min_pwrlevel; echo $4 > $BW; echo $4 > $MBW; }
floors(){ sboff; [ "$(cat $S 2>/dev/null)" = off ] && setlvl 400000 400000 $GMIN $DOFF || setlvl $L0 $B0 $G0 $D0; }
now_ms(){ read up _ < /proc/uptime; echo ${up%.*}${up#*.}0; }
worker(){ while :; do u=$(cat $U 2>/dev/null || echo 0); [ $(now_ms) -ge ${u%% *} ] && break; sleep 0.2; done; floors; rm -f $U.lock; }
trigger(){ [ "$(cat $S 2>/dev/null)" = off ] && return
  u=$(( $(now_ms) + $1 )); cur=$(cat $U 2>/dev/null || echo "0 x"); [ $u -gt ${cur%% *} ] && echo "$u full" > $U
  setlvl $LMAX $BMAX 0 $DMAX; sbon; [ -f $U.lock ] || { touch $U.lock; worker & } }
preload(){ tot=0; for p in $(cat /dev/t813_top 2>/dev/null); do d=$(dirname "$(pm path $p 2>/dev/null | head -1 | cut -d: -f2)")
    [ -d "$d" ] || continue
    for f in $(find $d -type f \( -name '*.apk' -o -name '*.odex' -o -name '*.vdex' -o -name '*.art' \) 2>/dev/null); do
      s=$(stat -c %s $f); tot=$((tot + s)); [ $tot -gt 314572800 ] && return; ionice -c 3 cat $f > /dev/null 2>&1; done; done; }
dumpsys power | grep -q "mWakefulness=Awake" && echo on > $S || echo off > $S; floors
( logcat -b events -T 1 -s screen_toggled:I 2>/dev/null | while read l; do case "$l" in *": 0"*|*" 0") echo off > $S; floors;; *": 1"*|*" 1") echo on > $S; floors; preload & ;; esac; done ) &
( logcat -b events -T 1 -s am_proc_start:I wm_on_create_called:I am_restart_activity:I 2>/dev/null | while read l; do trigger 4000; done ) &
( sleep 90; preload ) &
# re-assert floors every 30 s (boot-time state races, thermal-engine/other writers)
( while :; do sleep 60; [ -f $U.lock ] || { dumpsys power | grep -q 'mWakefulness=Awake' && echo on > $S || echo off > $S; floors; }; done ) &
wait
