#!/system/bin/sh
# deep.sh <pkg>: scroll + full gfxinfo breakdown + per-thread CPU during scroll + system state
p=${1:-com.zhiliaoapp.musically}; O=/data/local/tmp/deep_$(echo $p | tr . _).txt
sh /data/local/tmp/mute.sh >/dev/null; input keyevent 224
read W H <<EOT
$(dumpsys window displays | grep -oE 'cur=[0-9]+x[0-9]+' | head -1 | cut -d= -f2 | tr x ' ')
EOT
am force-stop $p; monkey -p $p -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 8
pid=$(pidof $p | cut -d' ' -f1)
dumpsys gfxinfo $p reset >/dev/null
for t in /proc/$pid/task/*; do echo "$(basename $t) $(cut -d' ' -f14,15 $t/stat) $(cat $t/comm)"; done > /data/local/tmp/t0
cat /proc/stat | head -9 > /data/local/tmp/s0
i=0; while [ $i -lt 8 ]; do input swipe $((W/2)) $((H*3/4)) $((W/2)) $((H/4)) 250; sleep 1.2; input swipe $((W/2)) $((H/4)) $((W/2)) $((H*3/4)) 250; sleep 1.2; i=$((i+1)); done
for t in /proc/$pid/task/*; do echo "$(basename $t) $(cut -d' ' -f14,15 $t/stat) $(cat $t/comm)"; done > /data/local/tmp/t1
cat /proc/stat | head -9 > /data/local/tmp/s1
{ echo "== $p res=${W}x${H} $(date +%T)"
  dumpsys gfxinfo $p | sed -n '/Stats since/,/HISTOGRAM/p' | grep -v HISTOGRAM
  echo "-- top threads (jiffies during 38s scroll)"
  awk 'NR==FNR{a[$1]=$2+$3;next}{d=$2+$3-a[$1]; if(d>0) print d, $4}' /data/local/tmp/t0 /data/local/tmp/t1 | sort -rn | head -12
  echo "-- per-cpu busy% during scroll"
  awk 'NR==FNR{for(i=2;i<=8;i++)t[$1]+=$i; id[$1]=$5+$6; next}{s=0;for(i=2;i<=8;i++)s+=$i; dt=s-t[$1]; di=$5+$6-id[$1]; if(dt>0) printf "%s %d%%  ", $1, 100*(dt-di)/dt}' /data/local/tmp/s0 /data/local/tmp/s1; echo
  echo "-- freqs now: $(for c in 0 4; do cat /sys/devices/system/cpu/cpu$c/cpufreq/scaling_cur_freq; done | tr '\n' ' ') gpu=$(cat /sys/class/kgsl/kgsl-3d0/gpuclk 2>/dev/null) temp=$(cat /sys/class/thermal/thermal_zone0/temp)"
  echo "-- mem: $(grep -E 'MemAvailable|SwapFree' /proc/meminfo | tr -s ' ' | tr '\n' ' ')"
  dumpsys meminfo $p | grep -E 'TOTAL PSS|Native Heap|Dalvik Heap|Graphics|GL mtrack|Code' | head -8
} > $O
cat $O
