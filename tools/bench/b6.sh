#!/system/bin/sh
# b6.sh [runs] [pkg]: N x jank2 (8 swipe pairs), prints each + avg + majfault delta
N=${1:-6}; P=${2:-com.zhiliaoapp.musically}
input keyevent 224
m0=$(grep pgmajfault /proc/vmstat | cut -d' ' -f2); s=0; i=0; k=0
while [ $i -lt $N ]; do
  r=$(sh /data/local/tmp/j3.sh $P 8)
  j=$(echo "$r" | grep -oE 'Janky frames: [0-9]+ \(([0-9.]+)%' | grep -oE '[0-9.]+%' | tr -d '%')
  echo "run$i $j | $r"
  i=$((i+1)); [ -z "$j" ] && continue
  s=$(echo "$s $j" | awk '{printf "%.2f", $1+$2}'); k=$((k+1))
done
m1=$(grep pgmajfault /proc/vmstat | cut -d' ' -f2)
echo "AVG($k) $(echo "$s $k" | awk '{printf "%.1f", $1/$2}')% majfault_delta=$((m1-m0)) free=$(grep MemFree /proc/meminfo | tr -s ' ' | cut -d' ' -f2)kB"
