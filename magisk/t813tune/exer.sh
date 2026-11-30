#!/system/bin/sh
# exer.sh <pkg> [rounds]: walk an app's screens so its JIT profile covers (almost) every path, then save the profile.
# Generic: taps each clickable element in the bottom nav strip (bottom 12% of screen), scrolls each tab, opens the first
# item in the middle of the screen, opens its comments/details, goes back. Sound muted by the caller.
p=$1; R=${2:-2}
read W H <<EOT
$(dumpsys window displays | grep -oE 'cur=[0-9]+x[0-9]+' | head -1 | cut -d= -f2 | tr x ' ')
EOT
navs(){ uiautomator dump /sdcard/x.xml >/dev/null 2>&1
  tr '>' '\n' < /sdcard/x.xml | grep 'clickable="true"' | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | grep -oE '[0-9]+' | paste - - - - |
  awk -v h=$H '{cy=($2+$4)/2; if (cy > h*0.88) printf "%d %d\n", ($1+$3)/2, cy}' | sort -u | head -6; }
scroll(){ i=0; while [ $i -lt $1 ]; do input swipe $((W/2)) $((H*3/4)) $((W/2)) $((H/4)) 220; sleep 1.5; i=$((i+1)); done; }
input keyevent 224; monkey -p $p -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 8
r=0; while [ $r -lt $R ]; do
  scroll 4
  for xy in $(navs | tr ' ' ','); do x=${xy%,*}; y=${xy#*,}
    input tap $x $y; sleep 3; scroll 3
    input tap $((W/2)) $((H*2/5)); sleep 3          # open an item
    uiautomator dump /sdcard/x.xml >/dev/null 2>&1   # comments / details buttons if present
    b=$(tr '>' '\n' < /sdcard/x.xml | grep -iE 'content-desc="[^"]*(comment|Comments|reply|more|details)' | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | grep -oE '[0-9]+' | tr '\n' ' ')
    set -- $b; [ -n "$4" ] && { input tap $(( ($1+$3)/2 )) $(( ($2+$4)/2 )); sleep 3; scroll 2; input keyevent 4; sleep 1.5; }
    input keyevent 4; sleep 2
  done
  r=$((r+1))
done
pid=$(pidof $p | cut -d' ' -f1); [ -n "$pid" ] && kill -USR1 $pid; sleep 6   # SIGUSR1 = ART saves profile now
for f in /data/misc/profiles/cur/0/$p/*.prof; do echo "$(stat -c %s $f) $f"; done
input keyevent 3
