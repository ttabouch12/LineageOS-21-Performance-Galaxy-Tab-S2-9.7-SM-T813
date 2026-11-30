#!/system/bin/sh
# cs.sh [pkg] [n]: cold start TotalTime x n (screen on), prints ms list + avg
P=${1:-com.zhiliaoapp.musically}; n=${2:-3}; input keyevent 224; s=0; i=0; L=""
A=$(cmd package resolve-activity --brief $P | tail -1)
while [ $i -lt $n ]; do am force-stop $P; sleep 2
 t=$(am start -W -n $A 2>/dev/null | grep TotalTime | grep -oE '[0-9]+'); L="$L $t"; s=$((s+t)); i=$((i+1)); sleep 6; done
echo "coldstart $P:$L avg=$((s/n))ms"; input keyevent 3
