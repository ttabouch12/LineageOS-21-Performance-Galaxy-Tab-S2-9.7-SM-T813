#!/system/bin/sh
# v9/v13 boost daemon: launch boost + screen-off floors (touch boost now in kernel cpu_boost)
# screen OFF -> all floors released (battery), screen ON -> floors back.
C=/sys/devices/system/cpu; K=/sys/class/kgsl/kgsl-3d0; U=/dev/t813_boost_until; S=/dev/t813_screen
glvl(){ i=0; for f in $(cat $K/gpu_available_frequencies); do [ $f -le $1 ] && { echo $i; return; }; i=$((i+1)); done; echo $((i-1)); }
GMIN=$(( $(echo $(cat $K/gpu_available_frequencies) | wc -w) - 1 )); G0=$(glvl 432000000); GT=$(glvl 550000000)
LMAX=$(cat $C/cpu0/cpufreq/cpuinfo_max_freq); BMAX=$(cat $C/cpu4/cpufreq/cpuinfo_max_freq)
L0=1017600; B0=1190400
# v13: launch boost also holds one sched_boost reference (refcounted knob: take/release exactly once)
SB=/proc/sys/kernel/sched_boost; SF=/dev/t813_sb_boost; rm -f $SF
sbon(){ [ -f $SF ] && return; touch $SF; echo 1 > $SB; }
sboff(){ [ -f $SF ] || return; rm -f $SF; echo 0 > $SB; }
setlvl(){ echo $1 > $C/cpu0/cpufreq/scaling_min_freq; echo $2 > $C/cpu4/cpufreq/scaling_min_freq; echo $3 > $K/min_pwrlevel; }
floors(){ sboff; [ "$(cat $S 2>/dev/null)" = off ] && setlvl 400000 400000 $GMIN || setlvl $L0 $B0 $G0; }
now_ms(){ read up _ < /proc/uptime; echo ${up%.*}${up#*.}0; }
worker(){ while :; do u=$(cat $U 2>/dev/null || echo 0); n=$(now_ms); [ $n -ge ${u%% *} ] && break; sleep 0.2; done; floors; rm -f $U.lock; }
trigger(){ [ "$(cat $S 2>/dev/null)" = off ] && return
  u=$(( $(now_ms) + $1 )); cur=$(cat $U 2>/dev/null || echo "0 x"); [ $u -gt ${cur%% *} ] && echo "$u $2" > $U
  case $2 in full) setlvl $LMAX $BMAX 0; sbon;; touch) [ "${cur#* }" = full ] && [ ${cur%% *} -gt $(now_ms) ] || setlvl $L0 1612800 $GT;; esac
  [ -f $U.lock ] || { touch $U.lock; worker & } }
dumpsys power | grep -q "mWakefulness=Awake" && echo on > $S || echo off > $S; floors
( logcat -b events -T 1 -s screen_toggled:I 2>/dev/null | while read l; do case "$l" in *": 0"*|*" 0") echo off > $S; floors;; *": 1"*|*" 1") echo on > $S; floors;; esac; done ) &
( logcat -b events -T 1 -s am_proc_start:I wm_on_create_called:I am_restart_activity:I 2>/dev/null | while read l; do trigger 3000 full; done ) &
wait
