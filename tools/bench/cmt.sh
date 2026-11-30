#!/system/bin/sh
# cmt.sh [n]: TikTok feed -> tap comments icon -> measure frames + audio underruns while sheet loads
p=com.zhiliaoapp.musically; n=${1:-5}; sh /data/local/tmp/mute.sh >/dev/null; input keyevent 224
monkey -p $p -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 10
i=0; while [ $i -lt $n ]; do
  uiautomator dump /sdcard/c.xml >/dev/null 2>&1
  b=$(tr '>' '\n' < /sdcard/c.xml | grep 'content-desc="Read or add comments' | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | grep -oE '[0-9]+' | tr '\n' ' ')
  set -- $b; [ -z "$4" ] && { echo "no comment btn"; input swipe 768 1500 768 500 250; sleep 3; i=$((i+1)); continue; }
  x=$(( ($1+$3)/2 )); y=$(( ($2+$4)/2 ))
  dumpsys gfxinfo $p reset >/dev/null; logcat -c
  input tap $x $y; sleep 3
  g=$(dumpsys gfxinfo $p | grep -E 'Total frames|Janky frames:|99th|Slow UI' | tr -s ' ' | tr '\n' '|')
  u=$(logcat -d | grep -ciE 'underrun|BUFFER TIMEOUT')
  echo "cmt$i underruns=$u | $g"
  input keyevent 4; sleep 1.5; input swipe 768 1500 768 500 250; sleep 4; i=$((i+1))
done
echo "-- cpusets: top=$(cat /dev/cpuset/top-app/cpus) fg=$(cat /dev/cpuset/foreground/cpus) bg=$(cat /dev/cpuset/background/cpus) sysbg=$(cat /dev/cpuset/system-background/cpus)"
pid=$(pidof $p); for t in /proc/$pid/task/*; do c=$(cat $t/comm); case "$c" in *udio*|*Track*|*AAudio*|*VOut*|*Audio*|*aoapp*|RenderThread) echo "$c nice=$(cut -d' ' -f19 $t/stat) policy=$(cut -d' ' -f41 $t/stat) cpuset=$(cat $t/cpuset 2>/dev/null)";; esac; done | sort | uniq -c | head -12
