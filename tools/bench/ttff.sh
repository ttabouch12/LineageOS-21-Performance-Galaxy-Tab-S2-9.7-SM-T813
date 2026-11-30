#!/system/bin/sh
# ttff.sh <pkg> <x> <y> [runs] [play-regex]: REAL tap on app-drawer icon -> (a) window displayed, (b) first video frame (logcat marker)
p=$1; x=$2; y=$3; n=${4:-3}; R=${5:-PumbaaPro started}; i=0; out=""
ms() { echo "$1" | awk '{split($2,t,":"); sub(/\./,":",t[3]); split(t[3],s,":"); printf "%d", ((t[1]*60+t[2])*60+s[1])*1000+s[2]}'; }
sh /data/local/tmp/mute.sh >/dev/null
while [ $i -lt $n ]; do
  [ -z "$WARM" ] && am force-stop $p; input keyevent 224; input keyevent 3; sleep 2
  input swipe 768 1600 768 300 300; sleep 2.5
  logcat -c; log -t TTFF tap_$p; input tap $x $y; sleep 14
  L=$(logcat -d -v time)
  t0=$(echo "$L" | grep -m1 "TTFF.*tap_$p" | cut -c1-18)
  t1=$(echo "$L" | grep -m1 -E "Displayed $p" | cut -c1-18)
  t2=$(echo "$L" | grep -m1 -E "$R" | cut -c1-18)
  a=$(( $(ms "$t1") - $(ms "$t0") )); [ -z "$t1" ] && a=NA
  b=NA; [ -n "$t2" ] && b=$(( $(ms "$t2") - $(ms "$t0") ))
  out="$out [win=${a}ms play=${b}ms]"; i=$((i+1))
done
echo "TTFF $p:$out"; input keyevent 3; sh /data/local/tmp/mute.sh >/dev/null
