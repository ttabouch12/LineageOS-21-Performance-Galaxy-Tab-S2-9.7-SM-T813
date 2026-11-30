#!/system/bin/sh
# warm.sh <pkg>: app kept in memory -> go home 15s -> relaunch; prints LaunchState + TotalTime
p=$1; A=$(cmd package resolve-activity --brief $p | tail -1); input keyevent 224
am start -W -n $A >/dev/null 2>&1; sleep 8; i=0; L=""
while [ $i -lt 3 ]; do input keyevent 3; sleep 15
  r=$(am start -W -n $A 2>/dev/null); L="$L $(echo "$r" | grep -oE 'LaunchState: [A-Z]+' | cut -d' ' -f2)/$(echo "$r" | grep TotalTime | grep -oE '[0-9]+')ms"; sleep 5; i=$((i+1)); done
echo "warm $p:$L"; input keyevent 3
